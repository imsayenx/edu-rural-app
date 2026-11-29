import 'dart:async';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/config/restriction_policy.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/ports/hardware_ports.dart';
import '../../domain/repositories/lesson_repository.dart';

class _QueueEntry {
  const _QueueEntry(this.lessonId, this.remoteUrl, this.declaredSizeBytes);
  final String lessonId;
  final String remoteUrl;
  final int declaredSizeBytes;
}

class _PolicyViolation implements Exception {}

/// Descarga los videos de las lecciones uno a la vez, solo cuando hay red,
/// batería suficiente y el archivo cumple los límites de
/// restricciones_cache.xml (peso, formato y cuota total de caché).
class BatteryAwareMediaDownloader implements MediaDownloaderPort {
  BatteryAwareMediaDownloader(
    this._lessonRepo,
    this._networkPort,
    this._policy, {
    Battery? battery,
  }) : _battery = battery ?? Battery();

  final LessonRepository _lessonRepo;
  final NetworkPort _networkPort;
  final RestrictionPolicy _policy;
  final Battery _battery;

  final List<_QueueEntry> _queue = [];
  bool _isProcessing = false;
  bool _paused = false;
  http.Client? _activeClient;
  Timer? _retryTimer;

  void _log(String m) => debugPrint('[EduRural/descarga] $m');

  @override
  Future<void> enqueueDeferredDownload(String lessonId, String remoteUrl, int declaredSizeBytes) async {
    // Restricción previa: formato y peso declarado, sin gastar datos
    if (!_policy.isFormatAllowed(_extensionOf(remoteUrl)) ||
        declaredSizeBytes > _policy.maxMediaBytes) {
      _log('$lessonId bloqueada antes de descargar (formato o peso declarado: $declaredSizeBytes bytes)');
      await _lessonRepo.updateMediaStatus(lessonId, null, DownloadStatus.blockedByPolicy);
      return;
    }

    if (!_queue.any((e) => e.lessonId == lessonId)) {
      _queue.add(_QueueEntry(lessonId, remoteUrl, declaredSizeBytes));
      await _lessonRepo.updateMediaStatus(lessonId, null, DownloadStatus.queued);
    }
    _paused = false;
    // Procesa en segundo plano sin bloquear la interfaz
    unawaited(_processNextInQueue());
  }

  @override
  Future<void> pauseAllDownloads() async {
    _paused = true;
    // Lo que no alcanzó a bajar vuelve a "pendiente" para reintentarse luego
    for (final entry in _queue) {
      await _lessonRepo.updateMediaStatus(entry.lessonId, null, DownloadStatus.notDownloaded);
    }
    _queue.clear();
    _activeClient?.close(); // Corta la descarga en curso
  }

  Future<void> _processNextInQueue() async {
    if (_isProcessing || _queue.isEmpty) return;

    // 1. Restricciones de red y batería antes de usar la radio celular
    final net = await _networkPort.getCurrentStatus();
    if (!await _hasOptimalConditions(net)) {
      // Se queda en QUEUED y se reintenta solo en 30 s
      _retryTimer?.cancel();
      _retryTimer = Timer(const Duration(seconds: 30), () => unawaited(_processNextInQueue()));
      return;
    }

    _isProcessing = true;
    final current = _queue.removeAt(0);
    File? partFile;

    try {
      final mediaDir = await _ensureMediaDirectory();

      // 2. Peso real del paquete (HEAD) antes de descargarlo
      final realSize = await _remoteSize(current.remoteUrl) ?? current.declaredSizeBytes;
      _log('${current.lessonId}: peso real $realSize bytes, límite ${_policy.maxMediaBytes} bytes');
      if (realSize > _policy.maxMediaBytes) {
        await _lessonRepo.updateMediaStatus(current.lessonId, null, DownloadStatus.blockedByPolicy);
        return;
      }
      if (realSize > _policy.maxBytesFor(isSlowOrMetered: net.isSlowOrMetered)) {
        // Cabe en Wi-Fi pero no en datos móviles: se reintenta con Wi-Fi
        await _lessonRepo.updateMediaStatus(current.lessonId, null, DownloadStatus.notDownloaded);
        return;
      }

      // 3. Cuota total de caché: libera espacio (LRU) o bloquea
      if (!await _makeRoomFor(realSize, mediaDir, exceptLessonId: current.lessonId)) {
        await _lessonRepo.updateMediaStatus(current.lessonId, null, DownloadStatus.blockedByPolicy);
        return;
      }

      await _lessonRepo.updateMediaStatus(current.lessonId, null, DownloadStatus.downloading);

      final target = File(p.join(mediaDir.path, '${current.lessonId}.${_extensionOf(current.remoteUrl)}'));
      partFile = File('${target.path}.part');
      await _download(current.remoteUrl, partFile, _policy.maxMediaBytes);
      await partFile.rename(target.path);
      partFile = null;

      await _lessonRepo.updateMediaStatus(current.lessonId, target.path, DownloadStatus.ready);
      _log('${current.lessonId}: descarga completa en ${target.path}');
    } on _PolicyViolation {
      _log('${current.lessonId}: el servidor envió más bytes que el límite');
      // El servidor mandó más bytes de los declarados
      await _lessonRepo.updateMediaStatus(current.lessonId, null, DownloadStatus.blockedByPolicy);
    } catch (e) {
      _log('${current.lessonId}: error de descarga -> $e');
      // Caída de red 2G/3G o pausa manual
      await _lessonRepo.updateMediaStatus(
        current.lessonId,
        null,
        _paused ? DownloadStatus.notDownloaded : DownloadStatus.failed,
      );
    } finally {
      if (partFile != null && await partFile.exists()) await partFile.delete();
      _activeClient = null;
      _isProcessing = false;
      if (!_paused) unawaited(_processNextInQueue());
    }
  }

  Future<bool> _hasOptimalConditions(NetworkStatus net) async {
    if (!net.isConnected) {
      _log('en espera: sin conexión');
      return false;
    }
    if (net.isSlowOrMetered && !_policy.allowOnMobileData) {
      _log('en espera: datos móviles no permitidos en el XML');
      return false;
    }

    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      final charging = state == BatteryState.charging || state == BatteryState.full;
      if (!charging && level < _policy.minBatteryPercent) {
        _log('en espera: batería $level % (mínimo ${_policy.minBatteryPercent} %) y sin cargar');
        return false;
      }
    } catch (_) {
      // Emuladores o equipos sin batería: no bloquear
    }
    return true;
  }

  Future<int?> _remoteSize(String url) async {
    try {
      final res = await http.head(Uri.parse(url)).timeout(_policy.requestTimeout);
      // Una página de error (403, 404...) no dice el peso real del video
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      return int.tryParse(res.headers['content-length'] ?? '');
    } catch (_) {
      return null;
    }
  }

  Future<void> _download(String url, File partFile, int maxBytes) async {
    final client = http.Client();
    _activeClient = client;
    try {
      final response = await client.send(http.Request('GET', Uri.parse(url))).timeout(_policy.requestTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final sink = partFile.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.stream) {
          received += chunk.length;
          if (received > maxBytes) throw _PolicyViolation();
          sink.add(chunk);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
    } finally {
      client.close();
    }
  }

  /// Borra los videos más antiguos hasta que [bytesNeeded] quepa en la cuota.
  Future<bool> _makeRoomFor(int bytesNeeded, Directory dir, {required String exceptLessonId}) async {
    if (bytesNeeded > _policy.cacheQuotaBytes) return false;

    final files = <File>[];
    await for (final e in dir.list()) {
      if (e is File && !e.path.endsWith('.part')) files.add(e);
    }
    final stats = {for (final f in files) f: await f.stat()};
    var used = stats.values.fold<int>(0, (sum, s) => sum + s.size);

    files.sort((a, b) => stats[a]!.modified.compareTo(stats[b]!.modified));
    for (final f in files) {
      if (used + bytesNeeded <= _policy.cacheQuotaBytes) break;
      final lessonId = p.basenameWithoutExtension(f.path);
      if (lessonId == exceptLessonId) continue;
      used -= stats[f]!.size;
      await f.delete();
      await _lessonRepo.updateMediaStatus(lessonId, null, DownloadStatus.notDownloaded);
    }
    return used + bytesNeeded <= _policy.cacheQuotaBytes;
  }

  Future<Directory> _ensureMediaDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'lessons_media')).create(recursive: true);
  }

  String _extensionOf(String url) {
    final path = Uri.tryParse(url)?.path ?? url;
    final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
    return ext.isEmpty ? 'mp4' : ext;
  }
}

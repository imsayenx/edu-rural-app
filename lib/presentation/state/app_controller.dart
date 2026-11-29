import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../di/container.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/ports/hardware_ports.dart';

/// Estado global de la app (equivale al store de Zustand de la versión RN).
class AppController extends ChangeNotifier {
  bool isReady = false;
  String? startupError;
  AppContainer? _container;
  List<Lesson> lessons = const [];
  Lesson? selectedLesson;
  NetworkStatus networkStatus = NetworkStatus.offline;
  String? lastSyncMessage;
  StreamSubscription<NetworkStatus>? _netSub;
  Timer? _pollTimer;

  Future<void> bootstrap() async {
    try {
      final container = await AppContainer.create();
      _container = container;
      networkStatus = await container.networkPort.getCurrentStatus();
      lessons = await container.lessonRepository.getLocalLessons();
      _netSub = container.networkPort.onStatusChanged.listen((status) {
        networkStatus = status;
        notifyListeners();
      });
      isReady = true;
    } catch (e) {
      startupError = 'No se pudo abrir el almacenamiento cifrado: $e';
    }
    notifyListeners();
  }

  Future<void> refreshLessons() async {
    final c = _container;
    if (c == null) return;
    lessons = await c.lessonRepository.getLocalLessons();
    if (selectedLesson != null) {
      selectedLesson = await c.lessonRepository.getLessonById(selectedLesson!.id);
    }
    notifyListeners();
  }

  Future<void> openLesson(String lessonId) async {
    final c = _container;
    if (c == null) return;
    // Caso de uso offline-first; encola descarga diferida si aplica
    await c.getLessonOfflineUseCase.execute(lessonId);
    // Se relee para ver el estado nuevo (QUEUED/DOWNLOADING) tras encolar
    selectedLesson = await c.lessonRepository.getLessonById(lessonId);
    lastSyncMessage = null;
    lessons = await c.lessonRepository.getLocalLessons();
    notifyListeners();
    _watchDownload();
  }

  /// Mientras el video de la lección abierta se descarga, refresca la
  /// pantalla cada 3 s para que el reproductor aparezca solo al terminar.
  void _watchDownload() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      final status = selectedLesson?.downloadStatus;
      if (status != DownloadStatus.queued && status != DownloadStatus.downloading) {
        _pollTimer?.cancel();
        return;
      }
      await refreshLessons();
    });
  }

  void closeLesson() {
    _pollTimer?.cancel();
    selectedLesson = null;
    unawaited(refreshLessons());
  }

  Future<void> submitLessonCompletion(String studentId, String lessonId, double score) async {
    final c = _container;
    if (c == null) return;
    await c.recordProgressUseCase.execute(
      id: 'prog_${DateTime.now().millisecondsSinceEpoch}',
      studentId: studentId,
      lessonId: lessonId,
      score: score,
    );
    // Intenta enviar ya; si no hay red queda cifrado en la cola local
    final syncedNow = await c.syncRepository.flushPendingQueue();
    lastSyncMessage = syncedNow
        ? 'Progreso guardado y sincronizado con la escuela.'
        : 'Sin red: progreso cifrado localmente. Se enviará al detectar señal.';
    notifyListeners();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _netSub?.cancel();
    super.dispose();
  }
}

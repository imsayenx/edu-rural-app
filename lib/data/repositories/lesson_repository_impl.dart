import '../../domain/entities/lesson.dart';
import '../../domain/ports/hardware_ports.dart';
import '../../domain/repositories/lesson_repository.dart';
import '../datasources/local/lesson_local_data_source.dart';
import '../datasources/remote/lesson_remote_data_source.dart';

class LessonRepositoryImpl implements LessonRepository {
  LessonRepositoryImpl(this._localDS, this._remoteDS, this._networkPort);

  final LessonLocalDataSource _localDS;
  final LessonRemoteDataSource _remoteDS;
  final NetworkPort _networkPort;

  @override
  Future<List<Lesson>> getLocalLessons() => _localDS.getAll();

  @override
  Future<Lesson?> getLessonById(String id) => _localDS.getById(id);

  @override
  Future<void> saveLessonsToCache(List<Lesson> lessons) => _localDS.upsertMany(lessons);

  @override
  Future<void> updateMediaStatus(String lessonId, String? localUri, DownloadStatus status) =>
      _localDS.updateMediaStatus(lessonId, localUri, status);

  /// Sincronización diferencial del catálogo (solo metadatos ligeros).
  @override
  Future<bool> syncCatalogDelta() async {
    final net = await _networkPort.getCurrentStatus();
    if (!net.isConnected) return false;

    final current = await _localDS.getAll();
    final lastUpdated = current.fold<int>(0, (max, l) => l.updatedAt > max ? l.updatedAt : max);

    final deltas = await _remoteDS.fetchUpdatedLessons(lastUpdated);
    if (deltas.isEmpty) return false;
    await _localDS.upsertMany(deltas);
    return true;
  }
}

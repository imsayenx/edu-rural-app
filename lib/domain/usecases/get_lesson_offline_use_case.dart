import '../entities/lesson.dart';
import '../ports/hardware_ports.dart';
import '../repositories/lesson_repository.dart';

class GetLessonOfflineUseCase {
  GetLessonOfflineUseCase(this._lessonRepo, this._networkPort, this._mediaDownloader);

  final LessonRepository _lessonRepo;
  final NetworkPort _networkPort;
  final MediaDownloaderPort _mediaDownloader;

  Future<Lesson?> execute(String lessonId) async {
    // 1. Prioridad absoluta a la caché local persistente (offline-first)
    final lesson = await _lessonRepo.getLessonById(lessonId);
    if (lesson == null) return null;

    // 2. Si falta el multimedia, delega a descarga diferida si hay red
    if (lesson.needsDownload) {
      final net = await _networkPort.getCurrentStatus();
      if (net.isConnected) {
        await _mediaDownloader.enqueueDeferredDownload(
          lesson.id,
          lesson.remoteMediaUrl,
          lesson.mediaSizeBytes,
        );
      }
    }
    return lesson;
  }
}

import '../entities/lesson.dart';

abstract interface class LessonRepository {
  Future<List<Lesson>> getLocalLessons();
  Future<Lesson?> getLessonById(String id);
  Future<void> saveLessonsToCache(List<Lesson> lessons);
  Future<void> updateMediaStatus(String lessonId, String? localUri, DownloadStatus status);
  Future<bool> syncCatalogDelta();
}

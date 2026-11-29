import '../entities/student_progress.dart';

abstract interface class SyncRepository {
  Future<void> saveProgressLocally(StudentProgress progress);
  Future<List<SyncQueueItem>> getPendingSyncItems(int limit);
  Future<void> markItemsAsSynced(List<String> itemIds, List<String> progressIds);
  Future<void> incrementRetryCount(String itemId);

  /// Envía un lote pendiente. true si subió algo.
  Future<bool> flushPendingQueue();
}

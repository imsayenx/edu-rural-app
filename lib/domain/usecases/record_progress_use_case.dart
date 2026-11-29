import '../entities/student_progress.dart';
import '../repositories/sync_repository.dart';

class RecordProgressUseCase {
  RecordProgressUseCase(this._syncRepo);

  final SyncRepository _syncRepo;

  Future<StudentProgress> execute({
    required String id,
    required String studentId,
    required String lessonId,
    required double score,
  }) async {
    final progress = StudentProgress(
      id: id,
      studentId: studentId,
      lessonId: lessonId,
      score: score,
      completedAt: DateTime.now().millisecondsSinceEpoch,
    );
    // Persiste localmente y encola para sincronización diferencial futura
    await _syncRepo.saveProgressLocally(progress);
    return progress;
  }
}

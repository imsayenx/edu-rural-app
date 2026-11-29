class StudentProgress {
  const StudentProgress({
    required this.id,
    required this.studentId,
    required this.lessonId,
    required this.score,
    required this.completedAt,
    this.synced = false,
  });

  final String id;
  final String studentId;
  final String lessonId;
  final double score;
  final int completedAt;

  /// false mientras espera una conexión 2G/3G estable.
  final bool synced;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'lessonId': lessonId,
        'score': score,
        'completedAt': completedAt,
        'synced': synced,
      };

  factory StudentProgress.fromJson(Map<String, dynamic> json) =>
      StudentProgress(
        id: json['id'] as String,
        studentId: json['studentId'] as String,
        lessonId: json['lessonId'] as String,
        score: (json['score'] as num).toDouble(),
        completedAt: (json['completedAt'] as num).toInt(),
        synced: json['synced'] as bool? ?? false,
      );
}

class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.entityType,
    required this.payloadJson,
    required this.retryCount,
    required this.createdAt,
  });

  final String id;
  final String entityType; // 'PROGRESS'
  final String payloadJson;
  final int retryCount;
  final int createdAt;
}

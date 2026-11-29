import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../domain/entities/lesson.dart';

class LessonLocalDataSource {
  LessonLocalDataSource(this._db);

  final Database _db;

  Future<List<Lesson>> getAll() async {
    final rows = await _db.query('lessons', orderBy: 'updated_at DESC');
    return rows.map(_mapRow).toList();
  }

  Future<Lesson?> getById(String id) async {
    final rows = await _db.query('lessons', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : _mapRow(rows.first);
  }

  Future<void> upsertMany(List<Lesson> lessons) async {
    if (lessons.isEmpty) return;
    await _db.transaction((txn) async {
      for (final lesson in lessons) {
        // No pisa el estado de descarga ni la ruta local ya existentes
        await txn.rawInsert('''
          INSERT INTO lessons (
            id, title, subject, summary_text, remote_media_url,
            local_media_uri, media_size_bytes, download_status, updated_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            title = excluded.title,
            subject = excluded.subject,
            summary_text = excluded.summary_text,
            remote_media_url = excluded.remote_media_url,
            media_size_bytes = excluded.media_size_bytes,
            updated_at = excluded.updated_at''', [
          lesson.id,
          lesson.title,
          lesson.subject,
          lesson.summaryText,
          lesson.remoteMediaUrl,
          lesson.localMediaUri,
          lesson.mediaSizeBytes,
          lesson.downloadStatus.dbValue,
          lesson.updatedAt,
        ]);
      }
    });
  }

  Future<void> updateMediaStatus(String lessonId, String? localUri, DownloadStatus status) {
    return _db.update(
      'lessons',
      {'local_media_uri': localUri, 'download_status': status.dbValue},
      where: 'id = ?',
      whereArgs: [lessonId],
    );
  }

  Lesson _mapRow(Map<String, Object?> row) => Lesson(
        id: row['id']! as String,
        title: row['title']! as String,
        subject: row['subject']! as String,
        summaryText: row['summary_text']! as String,
        remoteMediaUrl: row['remote_media_url']! as String,
        localMediaUri: row['local_media_uri'] as String?,
        mediaSizeBytes: (row['media_size_bytes'] as num?)?.toInt() ?? 0,
        downloadStatus: DownloadStatus.fromDb(row['download_status']! as String),
        updatedAt: (row['updated_at']! as num).toInt(),
      );
}

import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../core/config/restriction_policy.dart';
import '../../domain/entities/student_progress.dart';
import '../../domain/ports/hardware_ports.dart';
import '../../domain/repositories/sync_repository.dart';
import '../datasources/remote/lesson_remote_data_source.dart';

class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl(this._db, this._remoteDS, this._networkPort, this._policy);

  final Database _db;
  final LessonRemoteDataSource _remoteDS;
  final NetworkPort _networkPort;
  final RestrictionPolicy _policy;

  @override
  Future<void> saveProgressLocally(StudentProgress progress) async {
    // Transacción atómica: evita pérdida de datos si se apaga el teléfono
    await _db.transaction((txn) async {
      await txn.insert(
        'student_progress',
        {
          'id': progress.id,
          'student_id': progress.studentId,
          'lesson_id': progress.lessonId,
          'score': progress.score,
          'completed_at': progress.completedAt,
          'synced': 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'sync_queue',
        {
          'id': 'sync_${progress.id}',
          'entity_type': 'PROGRESS',
          'payload_json': jsonEncode(progress.toJson()),
          'retry_count': 0,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<List<SyncQueueItem>> getPendingSyncItems(int limit) async {
    final rows = await _db.query(
      'sync_queue',
      where: 'retry_count < ?',
      whereArgs: [_policy.syncMaxRetries],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows
        .map((r) => SyncQueueItem(
              id: r['id']! as String,
              entityType: r['entity_type']! as String,
              payloadJson: r['payload_json']! as String,
              retryCount: (r['retry_count']! as num).toInt(),
              createdAt: (r['created_at']! as num).toInt(),
            ))
        .toList();
  }

  @override
  Future<void> markItemsAsSynced(List<String> itemIds, List<String> progressIds) async {
    if (itemIds.isEmpty) return;
    await _db.transaction((txn) async {
      for (final id in itemIds) {
        await txn.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
      }
      for (final pid in progressIds) {
        await txn.update('student_progress', {'synced': 1}, where: 'id = ?', whereArgs: [pid]);
      }
    });
  }

  @override
  Future<void> incrementRetryCount(String itemId) => _db.rawUpdate(
        'UPDATE sync_queue SET retry_count = retry_count + 1 WHERE id = ?',
        [itemId],
      );

  /// Ciclo de sincronización diferencial por lotes pequeños
  /// (tamaño definido en <sincronizacion tamanoLote>).
  @override
  Future<bool> flushPendingQueue() async {
    final net = await _networkPort.getCurrentStatus();
    if (!net.isConnected) return false;

    final pending = await getPendingSyncItems(_policy.syncBatchSize);
    if (pending.isEmpty) return false;

    if (await _remoteDS.uploadProgressBatch(pending)) {
      await markItemsAsSynced(
        pending.map((i) => i.id).toList(),
        pending
            .map((i) => (jsonDecode(i.payloadJson) as Map<String, dynamic>)['id'] as String)
            .toList(),
      );
      return true;
    }

    for (final item in pending) {
      await incrementRetryCount(item.id);
    }
    return false;
  }
}

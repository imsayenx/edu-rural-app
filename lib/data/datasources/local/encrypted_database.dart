import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../domain/ports/hardware_ports.dart';

/// Base de datos SQLite cifrada en reposo con SQLCipher.
class EncryptedDatabase {
  EncryptedDatabase._();

  static const _fileName = 'edurural_secure.db';
  static const _schemaVersion = 1;
  static final _hexKey = RegExp(r'^[0-9a-fA-F]{64}$');

  static Database? _instance;
  static Future<Database>? _opening;

  static Future<Database> getInstance(SecureKeyPort keyPort) {
    if (_instance != null) return Future.value(_instance!);
    return _opening ??= _open(keyPort).then((db) => _instance = db);
  }

  static Future<Database> _open(SecureKeyPort keyPort) async {
    final masterKey = await keyPort.getOrCreateDatabaseKey();
    // Validación estricta de la llave antes de entregarla a SQLCipher
    if (!_hexKey.hasMatch(masterKey)) {
      throw StateError('Llave de cifrado SQLCipher inválida.');
    }

    final path = p.join(await getDatabasesPath(), _fileName);
    return openDatabase(
      path,
      password: masterKey,
      version: _schemaVersion,
      onCreate: (db, _) async {
        await _createSchema(db);
        await _seedInitialLessons(db);
      },
    );
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS lessons (
        id TEXT PRIMARY KEY NOT NULL,
        title TEXT NOT NULL,
        subject TEXT NOT NULL,
        summary_text TEXT NOT NULL,
        remote_media_url TEXT NOT NULL,
        local_media_uri TEXT,
        media_size_bytes INTEGER NOT NULL DEFAULT 0,
        download_status TEXT NOT NULL DEFAULT 'NOT_DOWNLOADED',
        updated_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS student_progress (
        id TEXT PRIMARY KEY NOT NULL,
        student_id TEXT NOT NULL,
        lesson_id TEXT NOT NULL,
        score REAL NOT NULL,
        completed_at INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id TEXT PRIMARY KEY NOT NULL,
        entity_type TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )''');
  }

  static Future<void> _seedInitialLessons(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    batch.insert('lessons', {
      'id': 'lec-mat-01',
      'title': 'Fracciones en la vida cotidiana',
      'subject': 'Matemáticas - 4to Grado',
      'summary_text':
          'Una fracción representa las partes iguales en que dividimos una unidad, '
              'como repartir una manzana o medir terrenos de cultivo.',
      'remote_media_url':
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
      'local_media_uri': null,
      'media_size_bytes': 1250000,
      'download_status': 'NOT_DOWNLOADED',
      'updated_at': now,
    });
    batch.insert('lessons', {
      'id': 'lec-cie-01',
      'title': 'El ciclo del agua y los cultivos',
      'subject': 'Ciencias Naturales - 4to Grado',
      'summary_text':
          'El agua circula continuamente entre los ríos, las nubes y la tierra '
              'mediante evaporación, condensación y precipitación.',
      'remote_media_url':
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
      'local_media_uri': null,
      'media_size_bytes': 1480000,
      'download_status': 'NOT_DOWNLOADED',
      'updated_at': now,
    });
    await batch.commit(noResult: true);
  }
}

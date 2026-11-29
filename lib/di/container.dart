import 'dart:async';

import '../core/config/restriction_policy.dart';
import '../data/datasources/local/encrypted_database.dart';
import '../data/datasources/local/lesson_local_data_source.dart';
import '../data/datasources/remote/lesson_remote_data_source.dart';
import '../data/repositories/lesson_repository_impl.dart';
import '../data/repositories/sync_repository_impl.dart';
import '../domain/usecases/get_lesson_offline_use_case.dart';
import '../domain/usecases/record_progress_use_case.dart';
import '../infrastructure/background/background_sync_worker.dart';
import '../infrastructure/media/battery_aware_media_downloader.dart';
import '../infrastructure/network/connectivity_adapter.dart';
import '../infrastructure/security/keystore_adapter.dart';

/// URL del API. Se cambia por entorno con:
/// flutter run --dart-define=API_BASE_URL=https://...
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://api.edurural-nicaragua.example.org/v1',
);

class AppContainer {
  AppContainer._({
    required this.policy,
    required this.networkPort,
    required this.lessonRepository,
    required this.syncRepository,
    required this.mediaDownloader,
    required this.getLessonOfflineUseCase,
    required this.recordProgressUseCase,
  });

  final RestrictionPolicy policy;
  final ConnectivityAdapter networkPort;
  final LessonRepositoryImpl lessonRepository;
  final SyncRepositoryImpl syncRepository;
  final BatteryAwareMediaDownloader mediaDownloader;
  final GetLessonOfflineUseCase getLessonOfflineUseCase;
  final RecordProgressUseCase recordProgressUseCase;

  static AppContainer? _instance;
  StreamSubscription<void>? _netSub;

  /// [startBackgroundServices] es false dentro del isolate de WorkManager.
  static Future<AppContainer> create({bool startBackgroundServices = true}) async {
    if (_instance != null) return _instance!;

    // 0. Archivo de restricción XML (límites de caché y multimedia)
    final policy = await RestrictionPolicy.load();

    // 1. Infraestructura base (seguridad y red)
    final keystore = KeystoreAdapter();
    final networkPort = ConnectivityAdapter();

    // 2. SQLite cifrado en reposo (SQLCipher)
    final db = await EncryptedDatabase.getInstance(keystore);

    // 3. Fuentes de datos y repositorios
    final localDS = LessonLocalDataSource(db);
    final remoteDS = LessonRemoteDataSource(baseUrl: kApiBaseUrl, timeout: policy.requestTimeout);
    final lessonRepository = LessonRepositoryImpl(localDS, remoteDS, networkPort);
    final syncRepository = SyncRepositoryImpl(db, remoteDS, networkPort, policy);

    // 4. Descargador diferido consciente de batería y de las restricciones
    final mediaDownloader = BatteryAwareMediaDownloader(lessonRepository, networkPort, policy);

    // 5. Casos de uso
    final container = AppContainer._(
      policy: policy,
      networkPort: networkPort,
      lessonRepository: lessonRepository,
      syncRepository: syncRepository,
      mediaDownloader: mediaDownloader,
      getLessonOfflineUseCase: GetLessonOfflineUseCase(lessonRepository, networkPort, mediaDownloader),
      recordProgressUseCase: RecordProgressUseCase(syncRepository),
    );

    if (startBackgroundServices) {
      // Tarea periódica en segundo plano
      await BackgroundSyncWorker.register(policy);

      // Reaccionar cuando vuelve o se pierde la señal
      container._netSub = networkPort.onStatusChanged.listen((status) {
        if (status.isConnected) {
          unawaited(container.runControlledSync());
        } else {
          unawaited(mediaDownloader.pauseAllDownloads());
        }
      });
    }

    return _instance = container;
  }

  /// Sube el progreso pendiente y baja el delta del catálogo.
  Future<bool> runControlledSync() async {
    final progressSynced = await syncRepository.flushPendingQueue();
    final catalogUpdated = await lessonRepository.syncCatalogDelta();
    return progressSynced || catalogUpdated;
  }

  Future<void> dispose() async => _netSub?.cancel();
}

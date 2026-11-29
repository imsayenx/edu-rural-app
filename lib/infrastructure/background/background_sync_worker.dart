import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/config/restriction_policy.dart';
import '../../di/container.dart';

const String kBackgroundSyncTask = 'EDURURAL_CONTROLLED_SYNC_TASK';

/// Punto de entrada del isolate de segundo plano (WorkManager / BGTaskScheduler).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, _) async {
    if (task != kBackgroundSyncTask) return true;
    try {
      WidgetsFlutterBinding.ensureInitialized();
      DartPluginRegistrant.ensureInitialized();
      final container = await AppContainer.create(startBackgroundServices: false);
      await container.runControlledSync();
      return true;
    } catch (_) {
      return false; // WorkManager lo reintentará con backoff
    }
  });
}

class BackgroundSyncWorker {
  static Future<void> register(RestrictionPolicy policy) async {
    await Workmanager().initialize(callbackDispatcher);
    await Workmanager().registerPeriodicTask(
      kBackgroundSyncTask,
      kBackgroundSyncTask,
      frequency: policy.syncInterval, // Mínimo 15 min para cuidar la batería
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
  }
}

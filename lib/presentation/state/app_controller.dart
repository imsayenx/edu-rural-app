import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../di/container.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/ports/hardware_ports.dart';

/// Estado global de la app (equivale al store de Zustand de la versión RN).
class AppController extends ChangeNotifier {
  bool isReady = false;
  String? startupError;
  AppContainer? _container;
  List<Lesson> lessons = const [];
  Lesson? selectedLesson;
  NetworkStatus networkStatus = NetworkStatus.offline;
  String? lastSyncMessage;
  StreamSubscription<NetworkStatus>? _netSub;

  Future<void> bootstrap() async {
    try {
      final container = await AppContainer.create();
      _container = container;
      networkStatus = await container.networkPort.getCurrentStatus();
      lessons = await container.lessonRepository.getLocalLessons();
      _netSub = container.networkPort.onStatusChanged.listen((status) {
        networkStatus = status;
        notifyListeners();
      });
      isReady = true;
    } catch (e) {
      startupError = 'No se pudo abrir el almacenamiento cifrado: $e';
    }
    notifyListeners();
  }

  Future<void> refreshLessons() async {
    final c = _container;
    if (c == null) return;
    lessons = await c.lessonRepository.getLocalLessons();
    if (selectedLesson != null) {
      selectedLesson = await c.lessonRepository.getLessonById(selectedLesson!.id);
    }
    notifyListeners();
  }

  Future<void> openLesson(String lessonId) async {
    final c = _container;
    if (c == null) return;
    // Caso de uso offline-first; encola descarga diferida si aplica
    selectedLesson = await c.getLessonOfflineUseCase.execute(lessonId);
    lastSyncMessage = null;
    lessons = await c.lessonRepository.getLocalLessons();
    notifyListeners();
  }

  void closeLesson() {
    selectedLesson = null;
    unawaited(refreshLessons());
  }

  Future<void> submitLessonCompletion(String studentId, String lessonId, double score) async {
    final c = _container;
    if (c == null) return;
    await c.recordProgressUseCase.execute(
      id: 'prog_${DateTime.now().millisecondsSinceEpoch}',
      studentId: studentId,
      lessonId: lessonId,
      score: score,
    );
    // Intenta enviar ya; si no hay red queda cifrado en la cola local
    final syncedNow = await c.syncRepository.flushPendingQueue();
    lastSyncMessage = syncedNow
        ? 'Progreso guardado y sincronizado con la escuela.'
        : 'Sin red: progreso cifrado localmente. Se enviará al detectar señal.';
    notifyListeners();
  }

  @override
  void dispose() {
    _netSub?.cancel();
    super.dispose();
  }
}

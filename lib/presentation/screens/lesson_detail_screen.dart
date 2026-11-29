import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../domain/entities/lesson.dart';
import '../state/app_controller.dart';

class LessonDetailScreen extends StatelessWidget {
  const LessonDetailScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final lesson = controller.selectedLesson;
    if (lesson == null) return const SizedBox.shrink();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: controller.closeLesson,
            child: const Text('← Volver a lecciones'),
          ),
        ),
        Text(lesson.subject,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(lesson.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
        const SizedBox(height: 12),
        if (lesson.isMediaReady)
          _LocalMediaPlayer(key: ValueKey(lesson.localMediaUri), path: lesson.localMediaUri!)
        else
          _DeferredBox(blocked: lesson.downloadStatus == DownloadStatus.blockedByPolicy),
        const SizedBox(height: 12),
        Text(lesson.summaryText,
            style: const TextStyle(fontSize: 16, height: 1.5, color: Color(0xFF1E293B))),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF15803D),
            padding: const EdgeInsets.all(14),
          ),
          onPressed: () => controller.submitLessonCompletion('est-nic-001', lesson.id, 95),
          child: const Text('Completar Lección (Guardar Offline)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
        if (controller.lastSyncMessage != null)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
            child: Text(controller.lastSyncMessage!, style: const TextStyle(fontSize: 13)),
          ),
      ],
    );
  }
}

class _DeferredBox extends StatelessWidget {
  const _DeferredBox({required this.blocked});

  final bool blocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: blocked ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            blocked ? 'Video no disponible en este teléfono' : 'Multimedia en descarga diferida',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: blocked ? const Color(0xFF991B1B) : const Color(0xFF92400E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            blocked
                ? 'El archivo supera el peso permitido para ahorrar datos y espacio. '
                    'Puedes estudiar la guía escrita sin conexión.'
                : 'El video se descargará automáticamente cuando haya señal estable y '
                    'batería suficiente. Puedes estudiar la guía escrita sin conexión.',
            style: TextStyle(fontSize: 13, color: blocked ? const Color(0xFF7F1D1D) : const Color(0xFF78350F)),
          ),
        ],
      ),
    );
  }
}

class _LocalMediaPlayer extends StatefulWidget {
  const _LocalMediaPlayer({super.key, required this.path});

  final String path;

  @override
  State<_LocalMediaPlayer> createState() => _LocalMediaPlayerState();
}

class _LocalMediaPlayerState extends State<_LocalMediaPlayer> {
  late final VideoPlayerController _video = VideoPlayerController.file(File(widget.path));

  @override
  void initState() {
    super.initState();
    _video.initialize().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_video.value.isInitialized) {
      return Container(
        height: 200,
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8)),
        child: const Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AspectRatio(
        aspectRatio: _video.value.aspectRatio,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            VideoPlayer(_video),
            VideoProgressIndicator(_video, allowScrubbing: true),
            Center(
              child: IconButton.filled(
                iconSize: 40,
                onPressed: () => setState(() {
                  _video.value.isPlaying ? _video.pause() : _video.play();
                }),
                icon: Icon(_video.value.isPlaying ? Icons.pause : Icons.play_arrow),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

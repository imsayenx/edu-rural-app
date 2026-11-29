import 'package:flutter/material.dart';

import '../../domain/entities/lesson.dart';
import '../state/app_controller.dart';
import '../widgets/connection_status_badge.dart';

const Map<DownloadStatus, String> _statusLabels = {
  DownloadStatus.notDownloaded: 'Solo texto (Video pendiente)',
  DownloadStatus.queued: 'En cola de descarga diferida',
  DownloadStatus.downloading: 'Descargando en segundo plano...',
  DownloadStatus.ready: 'Multimedia listo sin conexión',
  DownloadStatus.failed: 'Descarga pausada por red/batería',
  DownloadStatus.blockedByPolicy: 'Video bloqueado: excede el límite de peso',
};

class LessonsScreen extends StatelessWidget {
  const LessonsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'EduRural Nicaragua',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),
          ConnectionStatusBadge(status: controller.networkStatus),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: controller.refreshLessons,
              child: const Text('Actualizar estado local'),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refreshLessons,
              child: ListView.builder(
                itemCount: controller.lessons.length,
                itemBuilder: (context, i) => _LessonCard(
                  lesson: controller.lessons[i],
                  onTap: () => controller.openLesson(controller.lessons[i].id),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson, required this.onTap});

  final Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final blocked = lesson.downloadStatus == DownloadStatus.blockedByPolicy;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(lesson.subject,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(lesson.title,
                  style: const TextStyle(fontSize: 16, color: Color(0xFF0F172A), fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(_statusLabels[lesson.downloadStatus]!,
                  style: TextStyle(fontSize: 12, color: blocked ? const Color(0xFFB91C1C) : const Color(0xFF0369A1))),
            ],
          ),
        ),
      ),
    );
  }
}

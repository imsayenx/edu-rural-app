enum DownloadStatus {
  notDownloaded('NOT_DOWNLOADED'),
  queued('QUEUED'),
  downloading('DOWNLOADING'),
  ready('READY'),
  failed('FAILED'),

  /// El archivo excede el peso o formato permitido en restricciones_cache.xml.
  blockedByPolicy('BLOCKED_BY_POLICY');

  const DownloadStatus(this.dbValue);
  final String dbValue;

  static DownloadStatus fromDb(String value) => DownloadStatus.values
      .firstWhere((s) => s.dbValue == value, orElse: () => notDownloaded);
}

class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.subject,
    required this.summaryText,
    required this.remoteMediaUrl,
    required this.localMediaUri,
    required this.mediaSizeBytes,
    required this.downloadStatus,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String subject;

  /// Disponible siempre sin conexión.
  final String summaryText;

  /// URL del audio/video comprimido.
  final String remoteMediaUrl;

  /// Ruta en la caché local persistente.
  final String? localMediaUri;
  final int mediaSizeBytes;
  final DownloadStatus downloadStatus;

  /// Milisegundos desde epoch.
  final int updatedAt;

  bool get needsDownload =>
      downloadStatus == DownloadStatus.notDownloaded ||
      downloadStatus == DownloadStatus.failed;

  bool get isMediaReady =>
      downloadStatus == DownloadStatus.ready && localMediaUri != null;

  /// Formato JSON que entrega la API remota.
  factory Lesson.fromJson(Map<String, dynamic> json) => Lesson(
        id: json['id'] as String,
        title: json['title'] as String,
        subject: json['subject'] as String,
        summaryText: json['summaryText'] as String,
        remoteMediaUrl: json['remoteMediaUrl'] as String,
        localMediaUri: null,
        mediaSizeBytes: (json['mediaSizeBytes'] as num?)?.toInt() ?? 0,
        downloadStatus: DownloadStatus.notDownloaded,
        updatedAt: (json['updatedAt'] as num).toInt(),
      );
}

class NetworkStatus {
  const NetworkStatus({required this.isConnected, required this.isSlowOrMetered});

  final bool isConnected;

  /// true en datos móviles (2G/3G/4G) o conexión limitada.
  final bool isSlowOrMetered;

  static const offline = NetworkStatus(isConnected: false, isSlowOrMetered: true);
}

abstract interface class NetworkPort {
  Future<NetworkStatus> getCurrentStatus();
  Stream<NetworkStatus> get onStatusChanged;
}

abstract interface class MediaDownloaderPort {
  /// Programa una descarga diferida verificando batería, red y las
  /// restricciones de peso del archivo XML.
  Future<void> enqueueDeferredDownload(String lessonId, String remoteUrl, int declaredSizeBytes);
  Future<void> pauseAllDownloads();
}

abstract interface class SecureKeyPort {
  /// Obtiene o genera la llave maestra desde el almacenamiento seguro del
  /// hardware para cifrar la base de datos local en reposo.
  Future<String> getOrCreateDatabaseKey();
}

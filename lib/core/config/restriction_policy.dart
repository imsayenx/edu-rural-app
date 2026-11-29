import 'package:flutter/services.dart' show rootBundle;
import 'package:xml/xml.dart';

/// Ruta del archivo de restricción declarado en pubspec.yaml.
const String kRestrictionAssetPath = 'assets/config/restricciones_cache.xml';

/// Límites de cacheado offline-first y de peso multimedia leídos desde
/// `assets/config/restricciones_cache.xml`.
///
/// Si el XML falta o está mal formado se usan los valores por defecto,
/// que son los mismos que trae el archivo: la app nunca queda sin límites.
class RestrictionPolicy {
  const RestrictionPolicy({
    this.cacheStrategy = 'offline-first',
    this.cacheQuotaBytes = 150 * 1024 * 1024,
    this.catalogTtl = const Duration(hours: 24),
    this.maxMediaBytes = 3072 * 1024,
    this.allowedFormats = const {'mp4', 'm4a', 'mp3', 'webm'},
    this.minBatteryPercent = 20,
    this.allowOnMobileData = true,
    this.maxMediaBytesOnMobileData = 3072 * 1024,
    this.syncBatchSize = 10,
    this.syncMaxRetries = 5,
    this.requestTimeout = const Duration(seconds: 10),
    this.syncInterval = const Duration(minutes: 15),
  });

  final String cacheStrategy;
  final int cacheQuotaBytes;
  final Duration catalogTtl;
  final int maxMediaBytes;
  final Set<String> allowedFormats;
  final int minBatteryPercent;
  final bool allowOnMobileData;
  final int maxMediaBytesOnMobileData;
  final int syncBatchSize;
  final int syncMaxRetries;
  final Duration requestTimeout;
  final Duration syncInterval;

  static const RestrictionPolicy defaults = RestrictionPolicy();

  /// Carga la política desde los assets de la app.
  static Future<RestrictionPolicy> load() async {
    try {
      final raw = await rootBundle.loadString(kRestrictionAssetPath);
      return RestrictionPolicy.fromXml(raw);
    } catch (_) {
      return defaults;
    }
  }

  /// Interpreta el XML. Público para poder probarlo sin Flutter.
  factory RestrictionPolicy.fromXml(String raw) {
    final XmlElement root;
    try {
      root = XmlDocument.parse(raw).rootElement;
    } on XmlException {
      return defaults;
    }
    if (root.name.local != 'restricciones') return defaults;

    const d = defaults;
    final cache = root.getElement('cache');
    final catalogo = cache?.getElement('catalogo');
    final multimedia = root.getElement('multimedia');
    final descarga = multimedia?.getElement('descarga');
    final sync = root.getElement('sincronizacion');

    final formats = multimedia
        ?.getAttribute('formatosPermitidos')
        ?.split(',')
        .map((f) => f.trim().toLowerCase())
        .where((f) => f.isNotEmpty)
        .toSet();

    return RestrictionPolicy(
      cacheStrategy: cache?.getAttribute('estrategia') ?? d.cacheStrategy,
      cacheQuotaBytes:
          _mb(cache?.getAttribute('cuotaTotalMB')) ?? d.cacheQuotaBytes,
      catalogTtl: _int(catalogo?.getAttribute('tiempoVidaHoras')) != null
          ? Duration(hours: _int(catalogo!.getAttribute('tiempoVidaHoras'))!)
          : d.catalogTtl,
      maxMediaBytes: _kb(multimedia?.getAttribute('pesoMaximoPorArchivoKB')) ??
          d.maxMediaBytes,
      allowedFormats:
          (formats == null || formats.isEmpty) ? d.allowedFormats : formats,
      minBatteryPercent:
          _int(descarga?.getAttribute('bateriaMinimaPorcentaje'))
                  ?.clamp(0, 100) ??
              d.minBatteryPercent,
      allowOnMobileData:
          _bool(descarga?.getAttribute('permitirEnRedMovil')) ??
              d.allowOnMobileData,
      maxMediaBytesOnMobileData:
          _kb(descarga?.getAttribute('pesoMaximoRedMovilKB')) ??
              d.maxMediaBytesOnMobileData,
      syncBatchSize:
          _int(sync?.getAttribute('tamanoLote')) ?? d.syncBatchSize,
      syncMaxRetries:
          _int(sync?.getAttribute('reintentosMaximos')) ?? d.syncMaxRetries,
      requestTimeout: _int(sync?.getAttribute('timeoutSegundos')) != null
          ? Duration(seconds: _int(sync!.getAttribute('timeoutSegundos'))!)
          : d.requestTimeout,
      // Android no permite tareas periódicas de menos de 15 minutos.
      syncInterval: Duration(
        minutes: (_int(sync?.getAttribute('intervaloMinutos')) ??
                d.syncInterval.inMinutes)
            .clamp(15, 24 * 60),
      ),
    );
  }

  /// Peso máximo permitido según el tipo de red actual.
  int maxBytesFor({required bool isSlowOrMetered}) =>
      isSlowOrMetered ? maxMediaBytesOnMobileData : maxMediaBytes;

  bool isFormatAllowed(String extension) =>
      allowedFormats.contains(extension.toLowerCase());

  static int? _int(String? v) {
    final n = v == null ? null : int.tryParse(v.trim());
    return (n == null || n < 0) ? null : n;
  }

  static int? _kb(String? v) {
    final n = _int(v);
    return n == null ? null : n * 1024;
  }

  static int? _mb(String? v) {
    final n = _int(v);
    return n == null ? null : n * 1024 * 1024;
  }

  static bool? _bool(String? v) => switch (v?.trim().toLowerCase()) {
        'true' => true,
        'false' => false,
        _ => null,
      };
}

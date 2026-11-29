import 'package:connectivity_plus/connectivity_plus.dart';

import '../../domain/ports/hardware_ports.dart';

/// Adaptador de red sobre connectivity_plus.
///
/// connectivity_plus no expone la generación celular (2G/3G/4G), así que
/// cualquier conexión de datos móviles se trata como lenta o de pago y se le
/// aplican los límites de <descarga pesoMaximoRedMovilKB>.
class ConnectivityAdapter implements NetworkPort {
  ConnectivityAdapter([Connectivity? connectivity]) : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<NetworkStatus> getCurrentStatus() async =>
      _map(await _connectivity.checkConnectivity());

  @override
  Stream<NetworkStatus> get onStatusChanged =>
      _connectivity.onConnectivityChanged.map(_map).distinct(
            (a, b) => a.isConnected == b.isConnected && a.isSlowOrMetered == b.isSlowOrMetered,
          );

  NetworkStatus _map(List<ConnectivityResult> results) {
    final isConnected = results.any((r) => r != ConnectivityResult.none);
    if (!isConnected) return NetworkStatus.offline;

    final hasUnmetered = results.any((r) =>
        r == ConnectivityResult.wifi || r == ConnectivityResult.ethernet);
    return NetworkStatus(isConnected: true, isSlowOrMetered: !hasUnmetered);
  }
}

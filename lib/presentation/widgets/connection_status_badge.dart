import 'package:flutter/material.dart';

import '../../domain/ports/hardware_ports.dart';

class ConnectionStatusBadge extends StatelessWidget {
  const ConnectionStatusBadge({super.key, required this.status});

  final NetworkStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = !status.isConnected
        ? ('Modo Sin Conexión (Caché Local Activa)', const Color(0xFFB45309))
        : status.isSlowOrMetered
            ? ('Datos Móviles (Descarga Diferida y Limitada)', const Color(0xFF0369A1))
            : ('Conectado (Sincronización Lista)', const Color(0xFF15803D));

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

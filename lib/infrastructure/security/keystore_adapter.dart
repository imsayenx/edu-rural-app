import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/ports/hardware_ports.dart';

/// Guarda la llave de SQLCipher en Android Keystore / iOS Keychain.
class KeystoreAdapter implements SecureKeyPort {
  KeystoreAdapter([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              // Solo con el teléfono desbloqueado y sin copiarse a otro dispositivo
              iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
            );

  static const _dbKeyAlias = 'edurural_sqlcipher_master_key_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<String> getOrCreateDatabaseKey() async {
    // 1. Intentar recuperar la llave existente del enclave seguro
    final existing = await _storage.read(key: _dbKeyAlias);
    if (existing != null && existing.isNotEmpty) return existing;

    // 2. Generar una llave aleatoria de 256 bits (64 caracteres hex)
    final newKey = _randomHexKey(32);

    // 3. Guardarla cifrada por hardware
    await _storage.write(key: _dbKeyAlias, value: newKey);
    return newKey;
  }

  String _randomHexKey(int byteLength) {
    final rng = Random.secure();
    return List<int>.generate(byteLength, (_) => rng.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }
}

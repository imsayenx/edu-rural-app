import 'dart:io';

import 'package:edu_rural_app/core/config/restriction_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RestrictionPolicy (archivo de restricción XML)', () {
    test('lee el XML real del proyecto', () {
      final raw = File('assets/config/restricciones_cache.xml').readAsStringSync();
      final policy = RestrictionPolicy.fromXml(raw);

      expect(policy.cacheStrategy, 'offline-first');
      expect(policy.cacheQuotaBytes, 150 * 1024 * 1024);
      expect(policy.maxMediaBytes, 3072 * 1024);
      expect(policy.allowedFormats, containsAll(['mp4', 'mp3']));
      expect(policy.minBatteryPercent, 20);
      expect(policy.syncBatchSize, 10);
      expect(policy.syncMaxRetries, 5);
      expect(policy.requestTimeout, const Duration(seconds: 10));
      expect(policy.syncInterval, const Duration(minutes: 15));
    });

    test('aplica el límite menor en datos móviles', () {
      final policy = RestrictionPolicy.fromXml('''
        <restricciones>
          <multimedia pesoMaximoPorArchivoKB="2048">
            <descarga pesoMaximoRedMovilKB="512" />
          </multimedia>
        </restricciones>''');
      expect(policy.maxBytesFor(isSlowOrMetered: false), 2048 * 1024);
      expect(policy.maxBytesFor(isSlowOrMetered: true), 512 * 1024);
    });

    test('rechaza formatos no permitidos', () {
      final policy = RestrictionPolicy.fromXml(
          '<restricciones><multimedia formatosPermitidos="mp4, MP3" /></restricciones>');
      expect(policy.isFormatAllowed('MP4'), isTrue);
      expect(policy.isFormatAllowed('mp3'), isTrue);
      expect(policy.isFormatAllowed('avi'), isFalse);
    });

    test('nunca baja el intervalo de sincronización de 15 minutos', () {
      final policy = RestrictionPolicy.fromXml(
          '<restricciones><sincronizacion intervaloMinutos="1" /></restricciones>');
      expect(policy.syncInterval, const Duration(minutes: 15));
    });

    test('XML dañado o vacío usa los valores por defecto', () {
      expect(RestrictionPolicy.fromXml('<roto').maxMediaBytes,
          RestrictionPolicy.defaults.maxMediaBytes);
      expect(RestrictionPolicy.fromXml('<otraRaiz/>').cacheQuotaBytes,
          RestrictionPolicy.defaults.cacheQuotaBytes);
      expect(
          RestrictionPolicy.fromXml(
                  '<restricciones><cache cuotaTotalMB="-5"/></restricciones>')
              .cacheQuotaBytes,
          RestrictionPolicy.defaults.cacheQuotaBytes);
    });
  });
}

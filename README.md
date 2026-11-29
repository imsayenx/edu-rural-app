<div align="center">

# 📚 EduRural Nicaragua

**App educativa offline-first para escuelas rurales con señal 2G/3G intermitente**

![Flutter](https://img.shields.io/badge/Flutter-3.24%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.5%2B-0175C2?logo=dart&logoColor=white)
![Android](https://img.shields.io/badge/Android-probado%20en%20Galaxy%20A16-3DDC84?logo=android&logoColor=white)
![SQLCipher](https://img.shields.io/badge/SQLite-cifrado%20con%20SQLCipher-003B57?logo=sqlite&logoColor=white)
![Pruebas](https://img.shields.io/badge/pruebas-5%2F5%20aprobadas-009A44)

*Universidad Central de Nicaragua · Ingeniería en Sistemas · Desarrollo de Aplicaciones de Multimedia 2*
*Taller Práctico — Fase 2: Diseño del Entorno*

<img src="docs/pantallas_app.png" alt="Pantallas de EduRural" width="900">

</div>

---

## 🌾 ¿Qué es EduRural?

En muchas comunidades rurales la señal llega por ratos y los teléfonos son de gama baja.
EduRural permite que los estudiantes:

- 📖 **Lean las lecciones sin internet.** El texto vive siempre en el teléfono.
- 🎬 **Descarguen los videos solo cuando conviene**: con señal, con batería suficiente y si el video no pesa demasiado.
- 🔒 **Guarden su progreso cifrado** en el teléfono y lo envíen a la escuela cuando vuelva la señal.

---

## 🧩 Fase 2: Diseño del Entorno

| # | Decisión | Qué se hizo |
|:-:|---|---|
| **1** | **Entorno (IDE)** | **PhpStorm** con los plugins oficiales de Dart y Flutter. Las configuraciones de ejecución están en `.idea/runConfigurations/`. NetBeans se descartó porque no tiene soporte mantenido para Dart. |
| **2** | **Motor (Framework)** | **Flutter**, porque dibuja su propia interfaz y se ve igual en teléfonos nuevos y viejos, lo que resuelve la fragmentación de Android. Se migró desde React Native conservando la arquitectura limpia. |
| **3** | **Archivos de restricción (XML)** | `restricciones_cache.xml` limita la caché, el peso de los videos y la batería mínima. Los XML de Android obligan a usar HTTPS y bloquean el respaldo en la nube. |

### 📄 Archivo de restricción principal

`assets/config/restricciones_cache.xml`: la app lo lee al arrancar, así que los límites se cambian sin tocar el código.

```xml
<restricciones version="1">
  <cache estrategia="offline-first" cuotaTotalMB="150" desalojo="lru"/>
  <multimedia pesoMaximoPorArchivoKB="3072" formatosPermitidos="mp4,m4a,mp3,webm">
    <descarga bateriaMinimaPorcentaje="20" permitirEnRedMovil="true"/>
  </multimedia>
  <sincronizacion tamanoLote="10" reintentosMaximos="5"/>
</restricciones>
```

| Regla | Valor | Efecto |
|---|---|---|
| Estrategia de caché | offline-first | Siempre lee primero lo guardado en el teléfono |
| Cuota total | 150 MB | Si se llena, borra primero los videos más antiguos |
| Peso por video | 3 MB | Ningún video mayor se descarga |
| Batería mínima | 20 % | Sin cargador y por debajo de 20 %, la descarga espera |
| Lote de sincronización | 10 registros | El progreso viaja en paquetes pequeños |

**Archivos de Android** (`android/app/src/main/res/xml/`):

- `network_security_config.xml`: solo HTTPS, sin tráfico sin cifrar.
- `data_extraction_rules.xml` y `backup_rules.xml`: la base cifrada y los videos no se copian a la nube.

---

## 🎬 Videos de las lecciones

Son animaciones propias en español, guardadas en `media/` y muy livianas para redes 2G/3G:

| Lección | Archivo | Peso |
|---|---|---|
| Fracciones en la vida cotidiana | [`media/fracciones.mp4`](media/fracciones.mp4) | 63 KB |
| El ciclo del agua y los cultivos | [`media/ciclo_agua.mp4`](media/ciclo_agua.mp4) | 224 KB |

---

## 🚀 Cómo ejecutarlo

**Requisitos**

- [Flutter](https://docs.flutter.dev/get-started/install) 3.24 o superior.
- Android Studio con el **Android SDK**, las **Command-line Tools** y el **NDK 28.2.13676358** (lo necesita SQLCipher).
- Un teléfono Android con depuración USB o inalámbrica, o un emulador.

**Pasos**

```bash
git clone https://github.com/imsayenx/edu-rural-app.git
cd edu-rural-app
flutter pub get
flutter test        # 5 pruebas del archivo XML
flutter devices     # el teléfono o emulador debe aparecer
flutter run
```

> 💡 La primera compilación tarda varios minutos porque Gradle descarga sus dependencias.
> Para iOS (solo desde una Mac): `flutter create . --platforms=ios`.

---

## 🏗️ Arquitectura

```
lib/
├── core/config/        restriction_policy.dart   ← lee el XML de restricción
├── domain/             entidades, puertos, repositorios y casos de uso
├── data/               SQLite cifrado (SQLCipher), API remota, repositorios
├── infrastructure/     Keystore, red, descargador de videos, WorkManager
├── presentation/       estado, pantallas y widgets
├── di/container.dart   inyección de dependencias
└── main.dart
```

| Función | Paquete |
|---|---|
| Base de datos cifrada | `sqflite_sqlcipher` |
| Llave de cifrado | `flutter_secure_storage` |
| Red y batería | `connectivity_plus` · `battery_plus` |
| Sincronización en segundo plano | `workmanager` |
| Reproductor de video | `video_player` |
| Lectura del XML | `xml` |

---

## 📂 Documentos

| Documento | Contenido |
|---|---|
| [`docs/Fase2_Diseno_del_Entorno_EduRural.docx`](docs/Fase2_Diseno_del_Entorno_EduRural.docx) | Informe del Taller Práctico (Fase 2) |
| [`docs/Bitacora_de_Errores_EduRural.docx`](docs/Bitacora_de_Errores_EduRural.docx) | Los 13 errores del montaje, con su causa y solución |

---

<div align="center">

**Steven Antonio Escorcia Galiz** · [@imsayenx](https://github.com/imsayenx)
Universidad Central de Nicaragua · 2026

</div>



import 'package:flutter/material.dart';

import 'presentation/screens/lesson_detail_screen.dart';
import 'presentation/screens/lessons_screen.dart';
import 'presentation/state/app_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EduRuralApp());
}

class EduRuralApp extends StatefulWidget {
  const EduRuralApp({super.key});

  @override
  State<EduRuralApp> createState() => _EduRuralAppState();
}

class _EduRuralAppState extends State<EduRuralApp> {
  final _controller = AppController();

  @override
  void initState() {
    super.initState();
    _controller.bootstrap();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EduRural',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF0284C7),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        useMaterial3: true,
      ),
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final c = _controller;
          return PopScope(
            // El botón "atrás" de Android cierra la lección en vez de salir
            canPop: c.selectedLesson == null,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) c.closeLesson();
            },
            child: Scaffold(
              body: SafeArea(
                child: switch ((c.isReady, c.startupError, c.selectedLesson)) {
                  (_, final String error, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(error, textAlign: TextAlign.center),
                      ),
                    ),
                  (false, _, _) => const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('Iniciando almacenamiento cifrado...'),
                        ],
                      ),
                    ),
                  (true, _, null) => LessonsScreen(controller: c),
                  (true, _, _) => LessonDetailScreen(controller: c),
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

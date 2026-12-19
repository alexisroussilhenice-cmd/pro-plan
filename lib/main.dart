import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/shaders/shader_library.dart';
import 'core/theme/app_theme.dart';
import 'features/dev/dev_menu_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  unawaited(ShaderLibrary.warmUp());
  runApp(const VillageMauditApp());
}

class VillageMauditApp extends StatelessWidget {
  const VillageMauditApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Le Village Maudit',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const DevMenuScreen(),
    );
  }
}

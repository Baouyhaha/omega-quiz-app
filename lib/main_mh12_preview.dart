import 'package:flutter/material.dart';

import 'core/uy_theme.dart';
import 'routes.dart';
import 'views/mh12_lich_su_screen.dart';

void main() {
  runApp(const Mh12PreviewApp());
}

class Mh12PreviewApp extends StatelessWidget {
  const Mh12PreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: buildUyTheme(),
      home: const Mh12LichSuScreen(token: 'dev:thinh'),
      routes: appRoutes(),
    );
  }
}

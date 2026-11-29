import 'package:flutter/material.dart';

import 'core/uy_theme.dart';
import 'routes.dart';
import 'views/mh13_on_tap_cau_sai_screen.dart';

void main() {
  runApp(const StudyPreviewApp());
}

class StudyPreviewApp extends StatelessWidget {
  const StudyPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: buildUyTheme(),
      home: const Mh13OnTapCauSaiScreen(token: 'dev:thinh'),
      routes: appRoutes(),
    );
  }
}

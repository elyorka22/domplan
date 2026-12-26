import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme/dom_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DomPlanApp());
}

class DomPlanApp extends StatelessWidget {
  const DomPlanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ДомПлан',
      debugShowCheckedModeBanner: false,
      theme: buildDomTheme(),
      home: const HomeScreen(),
    );
  }
}

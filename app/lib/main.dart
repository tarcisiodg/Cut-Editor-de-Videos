import 'package:flutter/material.dart';
import 'app/theme.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const CutFlowApp());
}

class CutFlowApp extends StatelessWidget {
  const CutFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CutFlow Studio',
      debugShowCheckedModeBanner: false,
      theme: buildCutFlowTheme(),
      home: const HomeScreen(),
    );
  }
}

import 'package:flutter/material.dart';

import 'screens/analysis_screen.dart';
import 'services/api_service.dart';

void main() {
  runApp(NerApp(apiService: ApiService()));
}

class NerApp extends StatelessWidget {
  const NerApp({super.key, required this.apiService});

  final AnalysisApi apiService;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF5667A5);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      surface: const Color(0xFFFAF8FF),
    );

    return MaterialApp(
      title: 'NER Analysis',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFFAF8FF),
        fontFamily: 'Arial',
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: Color(0xFF8E8E98)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: seed, width: 1.5),
          ),
        ),
      ),
      home: AnalysisScreen(apiService: apiService),
    );
  }
}

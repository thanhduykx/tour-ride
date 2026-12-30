import 'package:flutter/material.dart';

import 'features/map/map_screen.dart';
import 'offline.dart';

void main() {
  runApp(const VietMapLiveFreeApp());
}

class VietMapLiveFreeApp extends StatelessWidget {
  const VietMapLiveFreeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tour',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1E88E5),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF1E88E5),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const TourHome(map: MapScreen()),
    );
  }
}

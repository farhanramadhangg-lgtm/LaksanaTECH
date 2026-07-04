import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LaksanaTeknikApp());
}

class LaksanaTeknikApp extends StatelessWidget {
  const LaksanaTeknikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Laksana Teknik',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeScreen(),
    );
  }
}

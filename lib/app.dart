import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

class AgentCityApp extends StatelessWidget {
  const AgentCityApp({super.key});

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF090D16);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AI Agent City',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF72D6C1),
          secondary: Color(0xFF8A9BFF),
          surface: Color(0xFF141B2A),
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
        cardTheme: CardThemeData(
          color: const Color(0xFF141B2A),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

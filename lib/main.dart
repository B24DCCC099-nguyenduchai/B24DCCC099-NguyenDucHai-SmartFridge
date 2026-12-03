import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() {
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0xFFF4F6F0),
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFFF4F6F0),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const SmartFridgeApp());
}

class SmartFridgeApp extends StatefulWidget {
  const SmartFridgeApp({super.key});

  @override
  State<SmartFridgeApp> createState() => _SmartFridgeAppState();
}

class _SmartFridgeAppState extends State<SmartFridgeApp> {
  UserAccount? _user;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF20724D);
    const background = Color(0xFFF4F6F0);
    return MaterialApp(
      title: 'SmartFridge',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          surface: background,
        ),
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFE7EAE4)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: green, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFE2A39A)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFBC5145), width: 1.5),
          ),
          errorStyle: const TextStyle(color: Color(0xFFB9473D), fontSize: 12),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFD8EBDD),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? green : const Color(0xFF65716A),
            );
          }),
        ),
      ),
      home: _user == null
          ? LoginScreen(onAuthenticated: (user) => setState(() => _user = user))
          : HomeScreen(
              user: _user!,
              onSignOut: () => setState(() => _user = null),
            ),
    );
  }
}

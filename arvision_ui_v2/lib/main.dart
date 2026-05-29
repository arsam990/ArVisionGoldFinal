import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/predict_screen.dart';
import 'screens/data_screen.dart';
import 'screens/profile_screen.dart'; // We will create this
import 'services/auth_service.dart';

void main() => runApp(const ARVisionApp());

class ARVisionApp extends StatelessWidget {
  const ARVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ARVision Gold',
      debugShowCheckedModeBanner: false,
      theme: ARVisionTheme.themeData,
      initialRoute: '/home', // Changed from /login to /home
      routes: {
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const HomeScreen(),
        '/predict': (_) => const PredictScreen(),
        '/data': (_) => const DataScreen(),
        '/profile': (context) {
          // ✨ NEW: Ab yeh hamesha asli logged-in user ki id uthayega
          return ProfileScreen(userId: AuthService.currentUserId);
        },
      },
      
    );
  }
}
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'firebase_options.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: bgColor,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  String? startError;
  try {
    await Firebase.initializeApp(options: firebaseOptions);
  } catch (e) {
    startError = e.toString();
  }
  runApp(PulseApp(startError: startError));
}

class PulseApp extends StatelessWidget {
  final String? startError;

  const PulseApp({super.key, this.startError});

  @override
  Widget build(BuildContext context) {
    final String? error = startError;
    Widget home;
    if (error != null) {
      home = StartErrorScreen(message: error);
    } else {
      home = const AuthGate();
    }
    return MaterialApp(
      title: 'Pulse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgColor,
        colorScheme: const ColorScheme.dark(
          primary: primaryColor,
          onPrimary: textColor,
          surface: bgColor,
          onSurface: textColor,
        ),
      ),
      home: home,
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final User? user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }
        return HomeScreen(user: user);
      },
    );
  }
}

class StartErrorScreen extends StatelessWidget {
  final String message;

  const StartErrorScreen({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Не удалось запустить Firebase',
                style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              const Text(
                'Проверьте файл firebase/google-services.json и пересоберите приложение.',
                style: TextStyle(color: mutedColor, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Text(message, style: const TextStyle(color: redColor, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

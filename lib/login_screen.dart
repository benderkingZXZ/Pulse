import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'register_screen.dart';
import 'ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool loading = false;
  String? error;
  String? info;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    final String email = emailController.text.trim();
    final String password = passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() {
        error = 'Введите email и пароль';
        info = null;
      });
      return;
    }
    setState(() {
      loading = true;
      error = null;
      info = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => error = authMessage(e.code, e.message));
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'Не удалось войти: $e');
    }
    if (!mounted) return;
    setState(() => loading = false);
  }

  Future<void> resetPassword() async {
    final String email = emailController.text.trim();
    if (email.isEmpty) {
      setState(() {
        error = 'Введите email, чтобы сбросить пароль';
        info = null;
      });
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      setState(() {
        info = 'Письмо для сброса пароля отправлено на $email';
        error = null;
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        error = authMessage(e.code, e.message);
        info = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = 'Не удалось отправить письмо: $e';
        info = null;
      });
    }
  }

  void openRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const RegisterScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              const PulseLogo(),
              const SizedBox(height: 40),
              const Text(
                'С возвращением',
                style: TextStyle(color: textColor, fontSize: 26, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Войдите, чтобы следить за доступностью сервисов',
                style: TextStyle(color: mutedColor, fontSize: 13),
              ),
              const SizedBox(height: 28),
              AppField(
                label: 'Email',
                hint: 'name@company.kz',
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              AppField(
                label: 'Пароль',
                hint: 'Введите пароль',
                controller: passwordController,
                obscure: true,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: resetPassword,
                  child: const Text(
                    'Забыли пароль?',
                    style: TextStyle(color: primaryColor, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (error != null) ...[
                MessageText(text: error!, color: redColor),
                const SizedBox(height: 12),
              ],
              if (info != null) ...[
                MessageText(text: info!, color: greenColor),
                const SizedBox(height: 12),
              ],
              PrimaryButton(text: 'Войти', onPressed: login, loading: loading),
              const SizedBox(height: 20),
              const OrDivider(),
              const SizedBox(height: 20),
              BottomLink(
                text: 'Нет аккаунта? ',
                linkText: 'Зарегистрироваться',
                onTap: openRegister,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

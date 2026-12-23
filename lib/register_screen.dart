import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'ui.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();
  bool agree = true;
  bool loading = false;
  String? error;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void goBack() {
    Navigator.of(context).pop();
  }

  Future<void> register() async {
    final String name = nameController.text.trim();
    final String email = emailController.text.trim();
    final String password = passwordController.text;
    if (name.isEmpty || name.length > 80) {
      setState(() => error = 'Введите имя, не длиннее 80 символов');
      return;
    }
    if (email.isEmpty) {
      setState(() => error = 'Введите email');
      return;
    }
    if (password.length < 8) {
      setState(() => error = 'Пароль должен быть не короче 8 символов');
      return;
    }
    if (password != confirmController.text) {
      setState(() => error = 'Пароли не совпадают');
      return;
    }
    if (!agree) {
      setState(() => error = 'Нужно согласиться с условиями использования');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final UserCredential credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      final User? user = credential.user;
      if (user != null) {
        try {
          await user.updateDisplayName(name);
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({'name': name, 'email': email}, SetOptions(merge: true));
        } catch (e) {
          debugPrint('profile save failed: $e');
        }
      }
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => error = authMessage(e.code, e.message));
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'Не удалось зарегистрироваться: $e');
    }
    if (!mounted) return;
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: goBack,
                icon: const Icon(Icons.chevron_left, size: 28),
              ),
              const SizedBox(height: 8),
              const PulseLogo(),
              const SizedBox(height: 20),
              const Text(
                'Создать аккаунт',
                style: TextStyle(color: textColor, fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Начните следить за доступностью сервисов за пару минут',
                style: TextStyle(color: mutedColor, fontSize: 13),
              ),
              const SizedBox(height: 20),
              AppField(
                label: 'Имя',
                hint: 'Ваше имя',
                controller: nameController,
              ),
              const SizedBox(height: 14),
              AppField(
                label: 'Email',
                hint: 'name@company.kz',
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              AppField(
                label: 'Пароль',
                hint: 'Минимум 8 символов',
                controller: passwordController,
                obscure: true,
              ),
              const SizedBox(height: 14),
              AppField(
                label: 'Повторите пароль',
                hint: 'Повторите пароль',
                controller: confirmController,
                obscure: true,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Checkbox(
                    value: agree,
                    onChanged: (value) => setState(() => agree = value ?? false),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Wrap(
                      children: [
                        Text(
                          'Я согласен с ',
                          style: TextStyle(color: mutedColor, fontSize: 12),
                        ),
                        Text(
                          'условиями использования',
                          style: TextStyle(color: primaryColor, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (error != null) ...[
                MessageText(text: error!, color: redColor),
                const SizedBox(height: 12),
              ],
              PrimaryButton(text: 'Зарегистрироваться', onPressed: register, loading: loading),
              const SizedBox(height: 20),
              const OrDivider(),
              const SizedBox(height: 20),
              BottomLink(
                text: 'Уже есть аккаунт? ',
                linkText: 'Войти',
                onTap: goBack,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

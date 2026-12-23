import 'package:flutter/material.dart';

const Color bgColor = Color(0xFF0A0D1A);
const Color cardColor = Color(0xFF111528);
const Color fieldColor = Color(0xFF141829);
const Color borderColor = Color(0xFF1E2338);
const Color primaryColor = Color(0xFF5169EE);
const Color secondaryButtonColor = Color(0xFF171B30);
const Color textColor = Color(0xFFFFFFFF);
const Color mutedColor = Color(0xFF8A90A8);
const Color greenColor = Color(0xFF3ED598);
const Color yellowColor = Color(0xFFF5B83D);
const Color redColor = Color(0xFFF0605D);

OutlineInputBorder fieldBorder(Color color) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );
}

String authMessage(String code, String? message) {
  switch (code) {
    case 'invalid-email':
      return 'Некорректный email';
    case 'user-disabled':
      return 'Аккаунт отключён';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Неверный email или пароль';
    case 'email-already-in-use':
      return 'Этот email уже зарегистрирован';
    case 'weak-password':
      return 'Слишком простой пароль';
    case 'too-many-requests':
      return 'Слишком много попыток, попробуйте позже';
    case 'network-request-failed':
      return 'Нет соединения с сетью';
    case 'operation-not-allowed':
      return 'В Firebase не включён вход по email и паролю';
    default:
      return 'Ошибка: $code ${message ?? ''}';
  }
}

Color statusColor(String status) {
  if (status == 'up') return greenColor;
  if (status == 'degraded') return yellowColor;
  if (status == 'down') return redColor;
  return mutedColor;
}

String statusText(String status) {
  if (status == 'up') return 'Работает';
  if (status == 'degraded') return 'Деградация';
  if (status == 'down') return 'Недоступен';
  return 'Проверяется';
}

String latencyText(int? ms) {
  if (ms == null) return '-';
  return '$ms мс';
}

String uptimeText(double? value) {
  if (value == null) return '-';
  return '${value.toStringAsFixed(2)}%';
}

String two(int number) {
  if (number < 10) return '0$number';
  return '$number';
}

String formatTime(DateTime time) {
  return '${two(time.day)}.${two(time.month)} ${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}

class PulseLogo extends StatelessWidget {
  const PulseLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.radio_button_checked, color: textColor, size: 22),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pulse',
              style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              'Мониторинг API и сервисов',
              style: TextStyle(color: mutedColor, fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }
}

class AppField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType keyboardType;

  const AppField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.obscure = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: mutedColor, fontSize: 12)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          style: const TextStyle(color: textColor, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: mutedColor, fontSize: 14),
            filled: true,
            fillColor: fieldColor,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: fieldBorder(borderColor),
            enabledBorder: fieldBorder(borderColor),
            focusedBorder: fieldBorder(primaryColor),
          ),
        ),
      ],
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool secondary;
  final bool loading;

  const PrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.secondary = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color background = secondary ? secondaryButtonColor : primaryColor;
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          disabledBackgroundColor: background,
          foregroundColor: textColor,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: textColor),
              )
            : Text(
                text,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}

class MessageText extends StatelessWidget {
  final String text;
  final Color color;

  const MessageText({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: TextStyle(color: color, fontSize: 13));
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: borderColor, height: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('или', style: TextStyle(color: mutedColor, fontSize: 12)),
        ),
        Expanded(child: Divider(color: borderColor, height: 1)),
      ],
    );
  }
}

class BottomLink extends StatelessWidget {
  final String text;
  final String linkText;
  final VoidCallback onTap;

  const BottomLink({
    super.key,
    required this.text,
    required this.linkText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(text, style: const TextStyle(color: mutedColor, fontSize: 13)),
        GestureDetector(
          onTap: onTap,
          child: Text(
            linkText,
            style: const TextStyle(
              color: primaryColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

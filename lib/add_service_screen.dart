import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'ui.dart';

class AddServiceScreen extends StatefulWidget {
  const AddServiceScreen({super.key});

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController urlController = TextEditingController();
  final TextEditingController codeController = TextEditingController(text: '200');
  final List<String> methods = ['GET', 'POST'];
  final List<String> intervals = ['30 сек', '60 сек', '5 мин', '15 мин'];
  final Map<String, int> intervalSeconds = {
    '30 сек': 30,
    '60 сек': 60,
    '5 мин': 300,
    '15 мин': 900,
  };
  String method = 'GET';
  String interval = '60 сек';
  bool notify = true;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    nameController.dispose();
    urlController.dispose();
    codeController.dispose();
    super.dispose();
  }

  void close() {
    Navigator.of(context).pop();
  }

  Future<void> save() async {
    final String name = nameController.text.trim();
    final String url = urlController.text.trim();
    final int? code = int.tryParse(codeController.text.trim());
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => error = 'Нужно войти в аккаунт');
      return;
    }
    if (name.isEmpty || name.length > 60) {
      setState(() => error = 'Название должно быть от 1 до 60 символов');
      return;
    }
    if (url.length > 500 || !RegExp(r'^https?://[^ ]+$').hasMatch(url)) {
      setState(() => error = 'Адрес должен начинаться с http:// или https://');
      return;
    }
    if (code == null || code < 100 || code > 599) {
      setState(() => error = 'Код ответа: число от 100 до 599');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await FirebaseFirestore.instance.collection('users/${user.uid}/services').add({
        'name': name,
        'url': url,
        'method': method,
        'intervalSec': intervalSeconds[interval] ?? 60,
        'expectedStatus': code,
        'notify': notify,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'nextCheckAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      Navigator.of(context).pop();
      return;
    } on TimeoutException {
      if (!mounted) return;
      Navigator.of(context).pop();
      return;
    } on FirebaseException catch (e) {
      if (!mounted) return;
      if (e.code == 'permission-denied') {
        setState(() => error = 'Нет доступа к базе. Проверьте, что правила Firestore загружены (firebase deploy).');
      } else {
        setState(() => error = 'Не удалось сохранить: ${e.code}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'Не удалось сохранить: $e');
    }
    if (!mounted) return;
    setState(() => saving = false);
  }

  Widget buildDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: mutedColor, fontSize: 12)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: fieldColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: cardColor,
              icon: const Icon(Icons.keyboard_arrow_down, color: mutedColor, size: 18),
              style: const TextStyle(color: textColor, fontSize: 14),
              items: [
                for (final item in items)
                  DropdownMenuItem<String>(value: item, child: Text(item)),
              ],
              onChanged: (newValue) {
                if (newValue != null) {
                  onChanged(newValue);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget buildNotifyRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: fieldColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Уведомления при сбое',
              style: TextStyle(color: textColor, fontSize: 14),
            ),
          ),
          Switch(
            value: notify,
            onChanged: (value) => setState(() => notify = value),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: close,
                    icon: const Icon(Icons.chevron_left, size: 28),
                  ),
                  const Text(
                    'Новый сервис',
                    style: TextStyle(color: textColor, fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppField(
                      label: 'Название',
                      hint: 'Orders API',
                      controller: nameController,
                    ),
                    const SizedBox(height: 16),
                    AppField(
                      label: 'URL для проверки',
                      hint: 'https://api.example.com/health',
                      controller: urlController,
                      keyboardType: TextInputType.url,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: buildDropdown(
                            'Метод',
                            method,
                            methods,
                            (value) => setState(() => method = value),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: buildDropdown(
                            'Интервал',
                            interval,
                            intervals,
                            (value) => setState(() => interval = value),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppField(
                      label: 'Ожидаемый код ответа',
                      hint: '200',
                      controller: codeController,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    buildNotifyRow(),
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      MessageText(text: error!, color: redColor),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: PrimaryButton(text: 'Отмена', onPressed: close, secondary: true),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(text: 'Сохранить', onPressed: save, loading: saving),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

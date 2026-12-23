import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'add_service_screen.dart';
import 'service_item.dart';
import 'service_screen.dart';
import 'ui.dart';

String servicesWord(int count) {
  final int last = count % 10;
  final int lastTwo = count % 100;
  if (last == 1 && lastTwo != 11) return 'сервис';
  if (last >= 2 && last <= 4 && (lastTwo < 12 || lastTwo > 14)) return 'сервиса';
  return 'сервисов';
}

int countStatus(List<ServiceItem> items, String status) {
  int count = 0;
  for (final item in items) {
    if (item.status == status) {
      count++;
    }
  }
  return count;
}

double? averageUptime(List<ServiceItem> items) {
  double sum = 0;
  int count = 0;
  for (final item in items) {
    final double? value = item.uptime;
    if (value != null) {
      sum += value;
      count++;
    }
  }
  if (count == 0) return null;
  return sum / count;
}

class HomeScreen extends StatefulWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  late Stream<QuerySnapshot<Map<String, dynamic>>> servicesStream;
  StreamSubscription<String>? tokenSubscription;
  StreamSubscription<RemoteMessage>? messageSubscription;

  @override
  void initState() {
    super.initState();
    servicesStream = FirebaseFirestore.instance
        .collection('users/${widget.user.uid}/services')
        .orderBy('createdAt')
        .snapshots();
    setupPush();
  }

  @override
  void dispose() {
    tokenSubscription?.cancel();
    messageSubscription?.cancel();
    super.dispose();
  }

  Future<void> saveToken(String token) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(widget.user.uid).set(
        {
          'fcmTokens': FieldValue.arrayUnion([token]),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('token save failed: $e');
    }
  }

  void showMessage(RemoteMessage message) {
    if (!mounted) return;
    final RemoteNotification? notification = message.notification;
    if (notification == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${notification.title ?? ''}\n${notification.body ?? ''}')),
    );
  }

  Future<void> setupPush() async {
    try {
      final FirebaseMessaging messaging = FirebaseMessaging.instance;
      messageSubscription = FirebaseMessaging.onMessage.listen(showMessage);
      tokenSubscription = messaging.onTokenRefresh.listen(saveToken);
      await messaging.requestPermission();
      final String? token = await messaging.getToken();
      if (token != null) {
        await saveToken(token);
      }
    } catch (e) {
      debugPrint('push setup failed: $e');
    }
  }

  Future<void> logout() async {
    try {
      final String? token = await FirebaseMessaging.instance
          .getToken()
          .timeout(const Duration(seconds: 3));
      if (token != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.user.uid)
            .update({
              'fcmTokens': FieldValue.arrayRemove([token]),
            })
            .timeout(const Duration(seconds: 3));
      }
    } catch (e) {
      debugPrint('token remove failed: $e');
    }
    await FirebaseAuth.instance.signOut();
  }

  void openAddService() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const AddServiceScreen()),
    );
  }

  void openService(ServiceItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ServiceScreen(uid: widget.user.uid, serviceId: item.id),
      ),
    );
  }

  Widget buildHeader(String title, String subtitle, bool withAdd) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: textColor, fontSize: 28, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: mutedColor, fontSize: 13)),
            ],
          ),
        ),
        if (withAdd)
          IconButton(
            onPressed: openAddService,
            icon: const Icon(Icons.add),
            style: IconButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: textColor,
            ),
          ),
      ],
    );
  }

  Widget buildCounter(String label, int value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: mutedColor, fontSize: 11)),
        ],
      ),
    );
  }

  Widget buildUptimeCard(List<ServiceItem> items) {
    final int up = countStatus(items, 'up');
    final int degraded = countStatus(items, 'degraded');
    final int down = countStatus(items, 'down');
    final int pending = countStatus(items, 'pending');

    String bannerText = 'Все системы работают';
    Color bannerColor = greenColor;
    if (items.isEmpty) {
      bannerText = 'Пока нет сервисов';
      bannerColor = mutedColor;
    } else if (down > 0) {
      bannerText = 'Недоступно: $down';
      bannerColor = redColor;
    } else if (degraded > 0) {
      bannerText = 'Деградация: $degraded';
      bannerColor = yellowColor;
    } else if (pending == items.length) {
      bannerText = 'Идёт первая проверка';
      bannerColor = mutedColor;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF121732), Color(0xFF1F2A5C)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: bannerColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(bannerText, style: TextStyle(color: bannerColor, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            uptimeText(averageUptime(items)),
            style: const TextStyle(color: textColor, fontSize: 40, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Средний аптайм по всем проверкам',
            style: TextStyle(color: mutedColor, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              buildCounter('Работает', up, greenColor),
              buildCounter('Деградация', degraded, yellowColor),
              buildCounter('Недоступно', down, redColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildServicesTitle(int count) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Сервисы',
            style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2447),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('$count', style: const TextStyle(color: mutedColor, fontSize: 12)),
        ),
      ],
    );
  }

  Widget buildServiceRow(ServiceItem item) {
    final Color color = statusColor(item.status);
    return InkWell(
      onTap: () => openService(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: mutedColor, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  latencyText(item.latencyMs),
                  style: const TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(statusText(item.status), style: TextStyle(color: color, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildServiceList(List<ServiceItem> items) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: const Text(
          'Сервисов пока нет. Нажмите + и добавьте первый адрес для проверки.',
          style: TextStyle(color: mutedColor, fontSize: 13),
        ),
      );
    }
    final List<Widget> rows = [];
    for (int i = 0; i < items.length; i++) {
      if (i > 0) {
        rows.add(const Divider(height: 1, color: borderColor));
      }
      rows.add(buildServiceRow(items[i]));
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(children: rows),
      ),
    );
  }

  Widget buildOverview(List<ServiceItem> items) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        buildHeader(
          'Мониторинг',
          '${items.length} ${servicesWord(items.length)} под наблюдением',
          true,
        ),
        const SizedBox(height: 20),
        buildUptimeCard(items),
        const SizedBox(height: 24),
        buildServicesTitle(items.length),
        const SizedBox(height: 12),
        buildServiceList(items),
      ],
    );
  }

  Widget buildServicesTab(List<ServiceItem> items) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        buildHeader('Сервисы', 'Все проверяемые адреса', true),
        const SizedBox(height: 20),
        buildServiceList(items),
      ],
    );
  }

  Widget buildSettingRow(IconData icon, String title) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: mutedColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: textColor, fontSize: 14),
            ),
          ),
          const Icon(Icons.chevron_right, color: mutedColor, size: 20),
        ],
      ),
    );
  }

  Widget buildSettings() {
    final String? name = widget.user.displayName;
    final String? email = widget.user.email;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        buildHeader('Настройки', 'Аккаунт и уведомления', false),
        const SizedBox(height: 20),
        buildSettingRow(Icons.person_outline, name ?? email ?? 'Профиль'),
        buildSettingRow(Icons.alternate_email, email ?? '-'),
        buildSettingRow(Icons.notifications_none, 'Уведомления'),
        buildSettingRow(Icons.info_outline, 'О приложении'),
        const SizedBox(height: 14),
        PrimaryButton(text: 'Выйти', onPressed: logout, secondary: true),
      ],
    );
  }

  Widget buildMessage(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: MessageText(text: text, color: redColor),
      ),
    );
  }

  Widget buildBody(AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot) {
    if (tab == 2) {
      return buildSettings();
    }
    if (snapshot.hasError) {
      return buildMessage('Не удалось загрузить сервисы: ${snapshot.error}');
    }
    final QuerySnapshot<Map<String, dynamic>>? data = snapshot.data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final List<ServiceItem> items = [
      for (final doc in data.docs) ServiceItem.fromMap(doc.id, doc.data()),
    ];
    if (tab == 0) {
      return buildOverview(items);
    }
    return buildServicesTab(items);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: servicesStream,
          builder: (context, snapshot) => buildBody(snapshot),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: borderColor)),
        ),
        child: BottomNavigationBar(
          currentIndex: tab,
          onTap: (index) => setState(() => tab = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: bgColor,
          selectedItemColor: primaryColor,
          unselectedItemColor: mutedColor,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded), label: 'Обзор'),
            BottomNavigationBarItem(icon: Icon(Icons.dns_rounded), label: 'Сервисы'),
            BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: 'Настройки'),
          ],
        ),
      ),
    );
  }
}

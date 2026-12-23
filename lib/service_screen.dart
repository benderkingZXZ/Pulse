import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'service_item.dart';
import 'ui.dart';

class ServiceScreen extends StatefulWidget {
  final String uid;
  final String serviceId;

  const ServiceScreen({super.key, required this.uid, required this.serviceId});

  @override
  State<ServiceScreen> createState() => _ServiceScreenState();
}

class _ServiceScreenState extends State<ServiceScreen> {
  late DocumentReference<Map<String, dynamic>> ref;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> serviceStream;
  late Stream<QuerySnapshot<Map<String, dynamic>>> checksStream;

  @override
  void initState() {
    super.initState();
    ref = FirebaseFirestore.instance.doc('users/${widget.uid}/services/${widget.serviceId}');
    serviceStream = ref.snapshots();
    checksStream = ref.collection('checks').orderBy('at', descending: true).limit(20).snapshots();
  }

  void close() {
    Navigator.of(context).pop();
  }

  Future<void> confirmDelete() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardColor,
        title: const Text('Удалить сервис?', style: TextStyle(color: textColor)),
        content: const Text(
          'История проверок тоже будет удалена.',
          style: TextStyle(color: mutedColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Удалить', style: TextStyle(color: redColor)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.delete().timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('delete failed: $e');
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Widget buildTopBar(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: close,
            icon: const Icon(Icons.chevron_left, size: 28),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: textColor, fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMetric(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: mutedColor, fontSize: 11)),
        ],
      ),
    );
  }

  Widget buildStatusCard(ServiceItem item) {
    final Color color = statusColor(item.status);
    final int? code = item.statusCode;
    final String? error = item.error;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                statusText(item.status),
                style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(item.url, style: const TextStyle(color: mutedColor, fontSize: 13)),
          const SizedBox(height: 16),
          Row(
            children: [
              buildMetric('Ответ', latencyText(item.latencyMs)),
              buildMetric('Код', code == null ? '-' : '$code'),
              buildMetric('Аптайм', uptimeText(item.uptime)),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 14),
            MessageText(text: 'Последняя ошибка: $error', color: redColor),
          ],
        ],
      ),
    );
  }

  Widget buildCheckRow(Map<String, dynamic> data) {
    final String status = (data['status'] as String?) ?? 'pending';
    final Object? at = data['at'];
    final String time = at is Timestamp ? formatTime(at.toDate()) : '';
    final int? code = (data['statusCode'] as num?)?.round();
    final int? latency = (data['latencyMs'] as num?)?.round();
    final String? error = data['error'] as String?;
    final String result = error ?? (code == null ? '-' : '$code');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: statusColor(status), shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(time, style: const TextStyle(color: mutedColor, fontSize: 12)),
          ),
          Text(result, style: const TextStyle(color: textColor, fontSize: 12)),
          const SizedBox(width: 12),
          SizedBox(
            width: 60,
            child: Text(
              latencyText(latency),
              textAlign: TextAlign.right,
              style: const TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildChecks() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: checksStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MessageText(text: 'Не удалось загрузить историю: ${snapshot.error}', color: redColor);
        }
        final QuerySnapshot<Map<String, dynamic>>? data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (data.docs.isEmpty) {
          return const MessageText(text: 'Проверок пока нет', color: mutedColor);
        }
        final List<Widget> rows = [];
        for (int i = 0; i < data.docs.length; i++) {
          if (i > 0) {
            rows.add(const Divider(height: 1, color: borderColor));
          }
          rows.add(buildCheckRow(data.docs[i].data()));
        }
        return Container(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(children: rows),
        );
      },
    );
  }

  Widget buildDetails(ServiceItem item) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        buildStatusCard(item),
        const SizedBox(height: 24),
        const Text(
          'Последние проверки',
          style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        buildChecks(),
        const SizedBox(height: 24),
        PrimaryButton(text: 'Удалить сервис', onPressed: confirmDelete, secondary: true),
      ],
    );
  }

  Widget buildContent(
    AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> snapshot,
    ServiceItem? item,
  ) {
    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: MessageText(text: 'Не удалось загрузить сервис: ${snapshot.error}', color: redColor),
        ),
      );
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (item == null) {
      return const Center(
        child: MessageText(text: 'Сервис удалён', color: mutedColor),
      );
    }
    return buildDetails(item);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: serviceStream,
          builder: (context, snapshot) {
            final Map<String, dynamic>? data = snapshot.data?.data();
            ServiceItem? item;
            if (data != null) {
              item = ServiceItem.fromMap(widget.serviceId, data);
            }
            return Column(
              children: [
                buildTopBar(item == null ? '' : item.name),
                Expanded(child: buildContent(snapshot, item)),
              ],
            );
          },
        ),
      ),
    );
  }
}

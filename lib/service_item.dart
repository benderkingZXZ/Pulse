class ServiceItem {
  final String id;
  final String name;
  final String url;
  final String status;
  final int? latencyMs;
  final int? statusCode;
  final double? uptime;
  final String? error;

  const ServiceItem({
    required this.id,
    required this.name,
    required this.url,
    required this.status,
    required this.latencyMs,
    required this.statusCode,
    required this.uptime,
    required this.error,
  });

  factory ServiceItem.fromMap(String id, Map<String, dynamic> data) {
    return ServiceItem(
      id: id,
      name: (data['name'] as String?) ?? '',
      url: (data['url'] as String?) ?? '',
      status: (data['status'] as String?) ?? 'pending',
      latencyMs: (data['lastLatencyMs'] as num?)?.round(),
      statusCode: (data['lastStatusCode'] as num?)?.round(),
      uptime: (data['uptime'] as num?)?.toDouble(),
      error: data['lastError'] as String?,
    );
  }
}

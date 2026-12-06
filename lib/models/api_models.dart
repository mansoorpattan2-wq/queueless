class QueueRequestSubmission {
  const QueueRequestSubmission({
    required this.idempotencyKey,
    required this.serviceCategory,
    required this.location,
    required this.customerName,
    this.notes,
  });

  final String idempotencyKey;
  final String serviceCategory;
  final String location;
  final String customerName;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'idempotency_key': idempotencyKey,
    'service_category': serviceCategory,
    'location': location,
    'customer_name': customerName,
    'notes': notes,
  };
}

class QueueRequestAcceptance {
  const QueueRequestAcceptance({
    required this.requestId,
    required this.status,
    required this.queueToken,
    required this.serverVersion,
    required this.acceptedAt,
  });

  final String requestId;
  final String status;
  final String queueToken;
  final int serverVersion;
  final DateTime acceptedAt;

  factory QueueRequestAcceptance.fromJson(Map<String, dynamic> json) {
    final requestId = json['request_id'];
    final status = json['status'];
    final queueToken = json['queue_token'];
    final serverVersion = json['server_version'];
    final acceptedAt = json['accepted_at'];

    if (requestId is! String ||
        status is! String ||
        status != 'accepted' ||
        queueToken is! String ||
        queueToken.isEmpty ||
        serverVersion is! num ||
        acceptedAt is! String) {
      throw const FormatException(
        'Server response is missing valid queue acceptance fields.',
      );
    }

    return QueueRequestAcceptance(
      requestId: requestId,
      status: status,
      queueToken: queueToken,
      serverVersion: serverVersion.toInt(),
      acceptedAt: DateTime.parse(acceptedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'request_id': requestId,
    'status': status,
    'queue_token': queueToken,
    'server_version': serverVersion,
    'accepted_at': acceptedAt.toIso8601String(),
  };
}

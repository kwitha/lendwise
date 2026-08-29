class NotificationModel {
  final int id;
  final String type;
  final String channel;
  final String message;
  final String status;
  final String? sentAt;
  final String? createdAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.channel,
    required this.message,
    required this.status,
    this.sentAt,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id:        json['id'] as int,
      type:      json['type'] as String,
      channel:   json['channel'] as String,
      message:   json['message'] as String,
      status:    json['status'] as String,
      sentAt:    json['sent_at'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }

  bool get isSent    => status == 'sent';
  bool get isFailed  => status == 'failed';
  bool get isPending => status == 'pending';
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exception.dart';
import 'package:dio/dio.dart';

class NotificationItem {
  final int id;
  final String type;
  final String channel;
  final String message;
  final String status;
  final String? sentAt;
  final String? createdAt;

  const NotificationItem({
    required this.id,
    required this.type,
    required this.channel,
    required this.message,
    required this.status,
    this.sentAt,
    this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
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

  String get typeLabel => switch (type) {
    'loan_disbursed'       => 'Loan Disbursed',
    'loan_approved'        => 'Loan Approved',
    'loan_rejected'        => 'Loan Rejected',
    'repayment_due'        => 'Repayment Due',
    'repayment_received'   => 'Repayment Received',
    'arrears_recorded'     => 'Arrears Recorded',
    'arrears_cleared'      => 'Arrears Cleared',
    'withdrawal_approved'  => 'Withdrawal',
    'withdrawal_completed' => 'Withdrawal Completed',
    'meeting_reminder'     => 'Meeting Reminder',
    _                      => 'Notification',
  };
}

class NotificationsData {
  final List<NotificationItem> notifications;
  final int total;
  final int unreadCount;
  final int currentPage;
  final int lastPage;

  const NotificationsData({
    required this.notifications,
    required this.total,
    required this.unreadCount,
    required this.currentPage,
    required this.lastPage,
  });
}

// ── Providers ─────────────────────────────────────────────────────
final notificationsProvider =
FutureProvider.autoDispose<NotificationsData>((ref) async {
  final dio = ref.watch(dioProvider);

  try {
    final response = await dio.get(
      ApiConstants.notifications,
    );

    print('========================================');
    print('NOTIFICATIONS STATUS: ${response.statusCode}');
    print('NOTIFICATIONS RESPONSE: ${response.data}');
    print('NOTIFICATIONS URL: ${response.requestOptions.uri}');
    print('========================================');

    final data = response.data as Map<String, dynamic>;

    final notificationsData = data['notifications'];

    final List<dynamic> list =
    notificationsData is Map<String, dynamic>
        ? (notificationsData['data'] as List<dynamic>? ?? [])
        : (notificationsData as List<dynamic>? ?? []);

    return NotificationsData(
      notifications: list
          .map(
            (n) => NotificationItem.fromJson(
          n as Map<String, dynamic>,
        ),
      )
          .toList(),

      total: notificationsData is Map<String, dynamic>
          ? (notificationsData['total'] as int? ?? list.length)
          : list.length,

      unreadCount: data['unread_count'] as int? ?? 0,

      currentPage: notificationsData is Map<String, dynamic>
          ? (notificationsData['current_page'] as int? ?? 1)
          : 1,

      lastPage: notificationsData is Map<String, dynamic>
          ? (notificationsData['last_page'] as int? ?? 1)
          : 1,
    );
  } on DioException catch (e) {
    print('========================================');
    print('NOTIFICATIONS DIO ERROR');
    print('MESSAGE: ${e.message}');
    print('TYPE: ${e.type}');
    print('STATUS CODE: ${e.response?.statusCode}');
    print('ERROR RESPONSE: ${e.response?.data}');
    print('URL: ${e.requestOptions.uri}');
    print('========================================');

    rethrow;
  }
});

// ── Notification Filter ───────────────────────────────────────────
final notificationFilterProvider =
    StateProvider<String>((ref) => 'all');
// all, sent, failed, pending
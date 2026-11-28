import 'json_helpers.dart';

/// A notification for the logged-in user (from GET /notifications).
/// The backend decides who receives each notification.
class AppNotification {
  final String id;
  final String? requestId;
  final String message;
  final DateTime time;
  bool isRead;

  AppNotification({
    required this.id,
    required this.requestId,
    required this.message,
    required this.time,
    required this.isRead,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) {
    return AppNotification(
      id: str(j, ['notification_id', 'id']),
      requestId: strOrNull(j, ['request_id']),
      message: str(j, ['message']),
      time: dateOrNull(j, ['created_at']) ?? DateTime.now(),
      isRead: boolValue(j, ['is_read']),
    );
  }

  /// The backend only sends a message, so we pick a short title from it.
  String get title {
    final m = message.toLowerCase();
    if (m.contains('estimate') || m.contains('quote')) return 'Estimate update';
    if (m.contains('received') ||
        m.contains('diagnos') ||
        m.contains('repairing') ||
        m.contains('ready') ||
        m.contains('collected') ||
        m.contains('status')) {
      return 'Repair update';
    }
    if (m.contains('request')) return 'Repair request';
    return 'Notification';
  }
}

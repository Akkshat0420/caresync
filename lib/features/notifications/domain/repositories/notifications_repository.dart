import 'package:caresync_staff/features/notifications/domain/entities/notification_log_entry.dart';

abstract class NotificationsRepository {
  Future<List<NotificationLogEntry>> fetchNotificationLogs({int limit = 50});
}

import 'package:caresync_staff/features/notifications/domain/entities/notification_log_entry.dart';
import 'package:equatable/equatable.dart';

enum NotificationsStatus { initial, loading, loaded, error }

enum NotificationChannelFilter { all, whatsapp, sms }

class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = NotificationsStatus.initial,
    this.logs = const <NotificationLogEntry>[],
    this.channelFilter = NotificationChannelFilter.all,
    this.errorMessage,
  });

  final NotificationsStatus status;
  final List<NotificationLogEntry> logs;
  final NotificationChannelFilter channelFilter;
  final String? errorMessage;

  List<NotificationLogEntry> get filteredLogs {
    switch (channelFilter) {
      case NotificationChannelFilter.all:
        return logs;
      case NotificationChannelFilter.whatsapp:
        return logs
            .where((e) => e.channel.toUpperCase() == 'WHATSAPP')
            .toList();
      case NotificationChannelFilter.sms:
        return logs.where((e) => e.channel.toUpperCase() == 'SMS').toList();
    }
  }

  int get totalCount => logs.length;
  int get deliveredCount => logs.where((e) => e.isDelivered).length;
  int get failedCount => logs.where((e) => e.isFailed).length;

  NotificationsState copyWith({
    NotificationsStatus? status,
    List<NotificationLogEntry>? logs,
    NotificationChannelFilter? channelFilter,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      logs: logs ?? this.logs,
      channelFilter: channelFilter ?? this.channelFilter,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, logs, channelFilter, errorMessage];
}

import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:equatable/equatable.dart';

/// Operational WhatsApp/SMS notification dispatch entry from `GET /api/v1/notifications/logs`.
class NotificationLogEntry extends Equatable {
  const NotificationLogEntry({
    required this.id,
    required this.recipientPhone,
    required this.channel,
    required this.templateName,
    required this.status,
    this.errorMessage,
    this.attemptsMade,
    this.jobId,
    this.createdAt,
    this.sentAt,
  });

  final String id;
  final String recipientPhone;
  final String channel;
  final String templateName;
  final String status;
  final String? errorMessage;
  final int? attemptsMade;
  final String? jobId;
  final String? createdAt;
  final String? sentAt;

  String get maskedRecipient => AppFormatters.maskPhone(recipientPhone);

  bool get isFailed =>
      status.toUpperCase() == 'FAILED' || (errorMessage?.isNotEmpty ?? false);

  bool get isDelivered =>
      status.toUpperCase() == 'SENT' ||
      status.toUpperCase() == 'DELIVERED' ||
      status.toUpperCase() == 'COMPLETED';

  @override
  List<Object?> get props => [
        id,
        recipientPhone,
        channel,
        templateName,
        status,
        errorMessage,
        attemptsMade,
        jobId,
        createdAt,
        sentAt,
      ];
}

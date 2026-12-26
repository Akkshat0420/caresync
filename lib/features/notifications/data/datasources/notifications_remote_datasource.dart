import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/features/notifications/domain/entities/notification_log_entry.dart';

class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<NotificationLogEntry>> fetchNotificationLogs({
    int limit = 50,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.notificationLogs,
      queryParameters: <String, dynamic>{'limit': limit},
    );

    final items = ResponseNormalizer.extractList(
      payload,
      const <String>['logs', 'notifications', 'items'],
    );

    final parsed = <NotificationLogEntry>[];
    for (final raw in items) {
      final map = ResponseNormalizer.asMap(raw);
      if (map == null) continue;
      final id = ResponseNormalizer.readString(
        map,
        const <String>['id', '_id', 'logId', 'jobId'],
      );
      final phone = ResponseNormalizer.readString(
        map,
        const <String>['recipientPhone', 'phone', 'to'],
      );
      if (id == null || phone == null) continue;

      parsed.add(
        NotificationLogEntry(
          id: id,
          recipientPhone: phone,
          channel: ResponseNormalizer.readString(map, const ['channel']) ??
              'WHATSAPP',
          templateName: ResponseNormalizer.readString(
                map,
                const <String>['templateName', 'template'],
              ) ??
              'CUSTOM',
          status:
              ResponseNormalizer.readString(map, const ['status']) ?? 'QUEUED',
          errorMessage: ResponseNormalizer.readString(
            map,
            const <String>[
              'errorMessage',
              'error',
              'failedReason',
              'failureReason',
            ],
          ),
          attemptsMade: ResponseNormalizer.readNum(
            map,
            const <String>['attemptsMade', 'retryCount', 'attempts'],
          )?.toInt(),
          jobId: ResponseNormalizer.readString(map, const ['jobId']),
          createdAt: ResponseNormalizer.readString(map, const ['createdAt']),
          sentAt: ResponseNormalizer.readString(map, const ['sentAt']),
        ),
      );
    }
    return parsed;
  }
}

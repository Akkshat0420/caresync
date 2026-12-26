import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:caresync_staff/features/notifications/domain/entities/notification_log_entry.dart';
import 'package:caresync_staff/features/notifications/domain/repositories/notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl({
    required NotificationsRemoteDataSource remoteDataSource,
  }) : _remote = remoteDataSource;

  final NotificationsRemoteDataSource _remote;

  @override
  Future<List<NotificationLogEntry>> fetchNotificationLogs({
    int limit = 50,
  }) async {
    try {
      return await _remote.fetchNotificationLogs(limit: limit);
    } on AppException catch (err) {
      throw Failure.fromException(err);
    } catch (err) {
      throw Failure.fromException(err);
    }
  }
}

import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:caresync_staff/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({required NotificationsRepository repository})
      : _repository = repository,
        super(const NotificationsState());

  final NotificationsRepository _repository;

  Future<void> loadLogs({int limit = 50}) async {
    emit(
      state.copyWith(
        status: NotificationsStatus.loading,
        clearError: true,
      ),
    );

    try {
      final logs = await _repository.fetchNotificationLogs(limit: limit);
      emit(
        state.copyWith(
          status: NotificationsStatus.loaded,
          logs: logs,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: NotificationsStatus.error,
          errorMessage: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: NotificationsStatus.error,
          errorMessage: 'Unable to load notification logs.',
        ),
      );
    }
  }

  void setChannelFilter(NotificationChannelFilter filter) {
    emit(state.copyWith(channelFilter: filter));
  }

  void reset() {
    emit(const NotificationsState());
  }
}

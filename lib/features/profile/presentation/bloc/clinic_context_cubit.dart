import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/profile/domain/repositories/profile_repository.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ClinicContextCubit extends Cubit<ClinicContextState> {
  ClinicContextCubit({required ProfileRepository profileRepository})
      : _repository = profileRepository,
        super(const ClinicContextState());

  final ProfileRepository _repository;

  Future<void> loadClinic() async {
    emit(
      state.copyWith(
        status: ClinicContextStatus.loading,
        clearError: true,
      ),
    );
    try {
      final clinic = await _repository.fetchClinicProfile();
      emit(
        state.copyWith(
          status: ClinicContextStatus.loaded,
          clinic: clinic,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: ClinicContextStatus.error,
          errorMessage: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: ClinicContextStatus.error,
          errorMessage: 'Unable to load clinic profile.',
        ),
      );
    }
  }

  void reset() {
    emit(const ClinicContextState());
  }
}

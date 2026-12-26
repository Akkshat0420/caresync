import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';
import 'package:equatable/equatable.dart';

enum ClinicContextStatus { initial, loading, loaded, error }

class ClinicContextState extends Equatable {
  const ClinicContextState({
    this.status = ClinicContextStatus.initial,
    this.clinic,
    this.errorMessage,
  });

  final ClinicContextStatus status;
  final ClinicProfile? clinic;
  final String? errorMessage;

  ClinicContextState copyWith({
    ClinicContextStatus? status,
    ClinicProfile? clinic,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ClinicContextState(
      status: status ?? this.status,
      clinic: clinic ?? this.clinic,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, clinic, errorMessage];
}

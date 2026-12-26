import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_text_field.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:caresync_staff/features/reception/presentation/bloc/reception_dashboard_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

class QrCheckInSheet extends StatefulWidget {
  const QrCheckInSheet({
    super.key,
    this.initialAppointment,
    this.initialDate,
  });

  final ReceptionAppointment? initialAppointment;
  final String? initialDate;

  static Future<QrCheckInOutcome?> show(
    BuildContext context, {
    ReceptionAppointment? appointment,
    String? initialDate,
  }) {
    return showModalBottomSheet<QrCheckInOutcome>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (_) => MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<ReceptionDashboardCubit>.value(
            value: context.read<ReceptionDashboardCubit>(),
          ),
          BlocProvider<ClinicContextCubit>.value(
            value: context.read<ClinicContextCubit>(),
          ),
        ],
        child: QrCheckInSheet(
          initialAppointment: appointment,
          initialDate: initialDate,
        ),
      ),
    );
  }

  @override
  State<QrCheckInSheet> createState() => _QrCheckInSheetState();
}

class _QrCheckInSheetState extends State<QrCheckInSheet> {
  final _formKey = GlobalKey<FormState>();
  final _clinicIdCtrl = TextEditingController();
  final _qrSecretCtrl = TextEditingController();
  final _appointmentIdCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final clinic = context.read<ClinicContextCubit>().state.clinic;
    _clinicIdCtrl.text = clinic?.id ?? '';
    _qrSecretCtrl.text = clinic?.qrSecret ?? '';

    final appt = widget.initialAppointment;
    _appointmentIdCtrl.text = appt?.id ?? '';
    _phoneCtrl.text = appt?.patientPhone ?? '';
    _dateCtrl.text = appt?.appointmentDate ??
        widget.initialDate ??
        AppFormatters.todayIstIso();
  }

  @override
  void dispose() {
    _clinicIdCtrl.dispose();
    _qrSecretCtrl.dispose();
    _appointmentIdCtrl.dispose();
    _phoneCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_appointmentIdCtrl.text.trim().isEmpty &&
        _phoneCtrl.text.trim().isEmpty) {
      setState(() {
        _error = 'Provide either Appointment ID or Patient Phone to check in.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final outcome = await context
        .read<ReceptionDashboardCubit>()
        .submitQrCheckIn(
          QrCheckInInput(
            clinicId: _clinicIdCtrl.text,
            qrSecret: _qrSecretCtrl.text,
            appointmentId: _appointmentIdCtrl.text,
            patientPhone: _phoneCtrl.text,
            appointmentDate: _dateCtrl.text,
          ),
        );

    if (!mounted) return;
    if (outcome != null) {
      Navigator.of(context).pop(outcome);
      return;
    }
    setState(() {
      _submitting = false;
      _error =
          context.read<ReceptionDashboardCubit>().state.actionError ??
              'Check-in failed. Verify gate code and patient record.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Arrival Check-In', style: textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Mark a booked patient as Arrived and push them to the doctor queue.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              CareSyncTextField(
                label: 'Clinic ID',
                controller: _clinicIdCtrl,
                hintText: 'Assigned clinic ID',
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Clinic ID required' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Gate Check-In Code',
                controller: _qrSecretCtrl,
                hintText: 'Clinic QR secret',
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Check-in code required'
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Appointment ID (Optional if Phone entered)',
                controller: _appointmentIdCtrl,
                hintText: 'Appointment ID',
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Patient Phone',
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                hintText: '10-digit mobile number',
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Appointment Date',
                controller: _dateCtrl,
                hintText: 'YYYY-MM-DD',
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _error!,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              CareSyncButton(
                label: 'Mark Patient Arrived',
                icon: LucideIcons.qrCode,
                isLoading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/caresync_text_field.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:caresync_staff/features/reception/presentation/bloc/reception_dashboard_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

class CollectPaymentSheet extends StatefulWidget {
  const CollectPaymentSheet({
    super.key,
    this.initialAppointment,
  });

  final ReceptionAppointment? initialAppointment;

  static Future<CreatedPaymentOutcome?> show(
    BuildContext context, {
    ReceptionAppointment? appointment,
  }) {
    return showModalBottomSheet<CreatedPaymentOutcome>(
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
        child: CollectPaymentSheet(initialAppointment: appointment),
      ),
    );
  }

  @override
  State<CollectPaymentSheet> createState() => _CollectPaymentSheetState();
}

class _CollectPaymentSheetState extends State<CollectPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _refIdCtrl = TextEditingController();
  final _patientNameCtrl = TextEditingController();
  final _patientPhoneCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();

  String _referenceType = 'CONSULTATION';
  String _paymentMethod = 'CASH';
  String _gateway = 'MANUAL';
  bool _submitting = false;
  String? _error;
  CreatedPaymentOutcome? _created;

  static const List<String> _refTypes = <String>[
    'CONSULTATION',
    'LAB',
    'PHARMACY',
  ];
  static const List<String> _methods = <String>['CASH', 'UPI', 'CARD'];
  static const List<String> _gateways = <String>[
    'MANUAL',
    'RAZORPAY',
    'CASHFREE',
  ];

  @override
  void initState() {
    super.initState();
    final appt = widget.initialAppointment;
    final defaultFee =
        context.read<ClinicContextCubit>().state.clinic?.defaultConsultationFee;
    _refIdCtrl.text = appt?.id ?? '';
    _patientNameCtrl.text = appt?.patientName ?? '';
    _patientPhoneCtrl.text = appt?.patientPhone ?? '';
    _amountCtrl.text = '${defaultFee ?? 500}';
  }

  @override
  void dispose() {
    _refIdCtrl.dispose();
    _patientNameCtrl.dispose();
    _patientPhoneCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = num.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) {
      setState(() => _error = 'Enter a valid amount greater than ₹0.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final outcome = await context.read<ReceptionDashboardCubit>().createPayment(
          CreatePaymentInput(
            referenceType: _referenceType,
            referenceId: _refIdCtrl.text,
            patientName: _patientNameCtrl.text,
            patientPhone: _patientPhoneCtrl.text,
            amount: amount,
            paymentMethod: _paymentMethod,
            gateway: _gateway,
          ),
        );

    if (!mounted) return;
    if (outcome != null) {
      setState(() {
        _submitting = false;
        _created = outcome;
      });
      return;
    }
    setState(() {
      _submitting = false;
      _error =
          context.read<ReceptionDashboardCubit>().state.actionError ??
              'Unable to create payment record.';
    });
  }

  static Uint8List? _decodeQrDataUrl(String? dataUrl) {
    if (dataUrl == null || !dataUrl.contains('base64,')) return null;
    try {
      final raw = dataUrl.split('base64,').last.trim();
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final created = _created;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: created != null
            ? _buildCreatedSummary(context, textTheme, created)
            : _buildForm(context, textTheme),
      ),
    );
  }

  Widget _buildCreatedSummary(
    BuildContext context,
    TextTheme textTheme,
    CreatedPaymentOutcome outcome,
  ) {
    final qrBytes = _decodeQrDataUrl(outcome.upiQrDataUrl);
    final upperStatus = outcome.paymentStatus.toUpperCase();

    return Column(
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
        Row(
          children: <Widget>[
            Expanded(
              child: Text('Payment Details', style: textTheme.headlineSmall),
            ),
            AppStatusBadge(
              label: upperStatus,
              tone: upperStatus == 'PAID'
                  ? StatusBadgeTone.success
                  : StatusBadgeTone.champagne,
              showDot: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        CareSyncCard(
          backgroundColor: AppColors.warmIvory,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                AppFormatters.formatInr(outcome.amount),
                style: textTheme.displaySmall?.copyWith(
                  color: AppColors.deepMineral,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${outcome.patientName ?? 'Patient'} · ${outcome.referenceType} · ${outcome.paymentMethod}',
                style: textTheme.bodySmall,
              ),
              if (qrBytes != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Image.memory(
                      qrBytes,
                      width: 180,
                      height: 180,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
              if (outcome.upiQrPayload != null &&
                  outcome.upiQrPayload!.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Scan UPI QR above and wait for verified payment confirmation.',
                  style: textTheme.labelSmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        CareSyncButton(
          label: 'Done',
          onPressed: () => Navigator.of(context).pop(outcome),
        ),
      ],
    );
  }

  Widget _buildForm(BuildContext context, TextTheme textTheme) {
    return Form(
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
          Text('Record Payment / UPI QR', style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Create a clinic payment record or generate a dynamic UPI QR code.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Department', style: textTheme.labelMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _refTypes.map((type) {
              final selected = _referenceType == type;
              return ChoiceChip(
                label: Text(type),
                selected: selected,
                selectedColor: AppColors.deepMineral,
                backgroundColor: AppColors.warmIvory,
                labelStyle: textTheme.labelMedium?.copyWith(
                  color: selected ? AppColors.white : AppColors.charcoal,
                ),
                onSelected: (_) => setState(() => _referenceType = type),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          CareSyncTextField(
            label: 'Reference ID (Appointment / Order)',
            controller: _refIdCtrl,
            hintText: 'Appointment or Order ID',
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Reference ID required'
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          CareSyncTextField(
            label: 'Patient Name',
            controller: _patientNameCtrl,
            hintText: 'Patient full name',
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Patient name required' : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: CareSyncTextField(
                  label: 'Phone',
                  controller: _patientPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  hintText: 'Mobile number',
                  validator: (v) => v == null || v.trim().length < 8
                      ? 'Valid phone required'
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: CareSyncTextField(
                  label: 'Amount (₹)',
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  hintText: '500',
                  validator: (v) => (num.tryParse(v?.trim() ?? '') ?? 0) <= 0
                      ? 'Valid amount required'
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Payment Method', style: textTheme.labelMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _methods.map((method) {
              final selected = _paymentMethod == method;
              return ChoiceChip(
                label: Text(method),
                selected: selected,
                selectedColor: AppColors.deepMineral,
                backgroundColor: AppColors.warmIvory,
                labelStyle: textTheme.labelMedium?.copyWith(
                  color: selected ? AppColors.white : AppColors.charcoal,
                ),
                onSelected: (_) => setState(() => _paymentMethod = method),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Collection Mode', style: textTheme.labelMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _gateways.map((gw) {
              final selected = _gateway == gw;
              return ChoiceChip(
                label: Text(gw),
                selected: selected,
                selectedColor: AppColors.forest,
                backgroundColor: AppColors.warmIvory,
                labelStyle: textTheme.labelMedium?.copyWith(
                  color: selected ? AppColors.white : AppColors.charcoal,
                ),
                onSelected: (_) => setState(() => _gateway = gw),
              );
            }).toList(),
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
            label: 'Generate Bill / Record Payment',
            icon: LucideIcons.qrCode,
            isLoading: _submitting,
            onPressed: _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}

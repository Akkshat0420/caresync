import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_text_field.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:caresync_staff/features/reception/presentation/bloc/reception_dashboard_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

class BookAppointmentSheet extends StatefulWidget {
  const BookAppointmentSheet({
    super.key,
    required this.doctors,
    required this.initialDate,
    this.initialDoctorId,
  });

  final List<DoctorOption> doctors;
  final String initialDate;
  final String? initialDoctorId;

  static Future<bool> show(
    BuildContext context, {
    required List<DoctorOption> doctors,
    required String initialDate,
    String? initialDoctorId,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (_) => BlocProvider<ReceptionDashboardCubit>.value(
        value: context.read<ReceptionDashboardCubit>(),
        child: BookAppointmentSheet(
          doctors: doctors,
          initialDate: initialDate,
          initialDoctorId: initialDoctorId,
        ),
      ),
    );
    return result ?? false;
  }

  @override
  State<BookAppointmentSheet> createState() => _BookAppointmentSheetState();
}

class _BookAppointmentSheetState extends State<BookAppointmentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _slotCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  late String _doctorId;
  String _gender = 'MALE';
  List<AppointmentSlotOption> _slots = const <AppointmentSlotOption>[];
  bool _loadingSlots = false;
  String? _slotError;
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _dateCtrl.text = widget.initialDate.isNotEmpty
        ? widget.initialDate
        : AppFormatters.todayIstIso();
    _doctorId = widget.initialDoctorId?.isNotEmpty == true
        ? widget.initialDoctorId!
        : (widget.doctors.isNotEmpty ? widget.doctors.first.id : '');
    if (_doctorId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadSlots());
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    _dateCtrl.dispose();
    _slotCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final parsed = DateTime.tryParse(_dateCtrl.text.trim()) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 120)),
    );
    if (picked != null && mounted) {
      _dateCtrl.text = AppFormatters.formatDateIso(picked);
      await _loadSlots();
    }
  }

  Future<void> _loadSlots() async {
    if (_doctorId.isEmpty || _dateCtrl.text.trim().isEmpty) return;
    setState(() {
      _loadingSlots = true;
      _slotError = null;
    });
    try {
      final list = await context.read<ReceptionDashboardCubit>().loadSlots(
            doctorId: _doctorId,
            date: _dateCtrl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _slots = list;
        _loadingSlots = false;
        final firstOpen = list.where((s) => s.available).firstOrNull;
        if (_slotCtrl.text.trim().isEmpty && firstOpen != null) {
          _slotCtrl.text = firstOpen.slotTime;
        }
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loadingSlots = false;
        _slotError = 'Could not load slot availability.';
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_doctorId.isEmpty) {
      setState(() => _submitError = 'Please select a doctor.');
      return;
    }

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    final created =
        await context.read<ReceptionDashboardCubit>().bookAppointment(
              BookAppointmentInput(
                doctorId: _doctorId,
                patientName: _nameCtrl.text,
                patientPhone: _phoneCtrl.text,
                patientAge: int.tryParse(_ageCtrl.text.trim()),
                patientGender: _gender,
                appointmentDate: _dateCtrl.text.trim(),
                slotTime: _slotCtrl.text.trim(),
                notes: _notesCtrl.text,
              ),
            );

    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _submitting = false;
      _submitError =
          context.read<ReceptionDashboardCubit>().state.actionError ??
              'Could not book appointment. Verify slot availability.';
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
              Text('Book Appointment', style: textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Schedule an OPD slot and generate a patient queue token.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              if (widget.doctors.isNotEmpty) ...<Widget>[
                Text('Doctor', style: textTheme.labelMedium),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: widget.doctors.any((d) => d.id == _doctorId)
                      ? _doctorId
                      : widget.doctors.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(),
                  items: widget.doctors
                      .map(
                        (d) => DropdownMenuItem<String>(
                          value: d.id,
                          child: Text(
                            d.specialization != null &&
                                    d.specialization!.isNotEmpty
                                ? '${d.name} (${d.specialization})'
                                : d.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() => _doctorId = val);
                    _loadSlots();
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Date',
                      controller: _dateCtrl,
                      hintText: 'YYYY-MM-DD',
                      suffixIcon: IconButton(
                        tooltip: 'Choose date',
                        onPressed: _pickDate,
                        icon: const Icon(LucideIcons.calendar, size: 18),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Date required' : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  CareSyncButton(
                    label: 'Slots',
                    variant: CareSyncButtonVariant.outline,
                    expanded: false,
                    isLoading: _loadingSlots,
                    onPressed: _loadingSlots ? null : _loadSlots,
                  ),
                ],
              ),
              if (_slotError != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  _slotError!,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
                ),
              ],
              if (_slots.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text('Available Slots', style: textTheme.labelMedium),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _slots.map((slot) {
                    final selected = _slotCtrl.text.trim() == slot.slotTime;
                    final cap = slot.remainingCapacity != null
                        ? ' (${slot.remainingCapacity})'
                        : '';
                    return ChoiceChip(
                      label: Text('${slot.slotTime}$cap'),
                      selected: selected,
                      selectedColor: AppColors.deepMineral,
                      backgroundColor: AppColors.warmIvory,
                      labelStyle: textTheme.labelMedium?.copyWith(
                        color: !slot.available
                            ? AppColors.secondaryText
                            : selected
                                ? AppColors.white
                                : AppColors.charcoal,
                      ),
                      onSelected: slot.available
                          ? (_) => setState(() => _slotCtrl.text = slot.slotTime)
                          : null,
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Slot Time (HH:mm)',
                controller: _slotCtrl,
                hintText: '10:15',
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Slot time required' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Patient Name',
                controller: _nameCtrl,
                hintText: 'Full name',
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Name required' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Patient Phone',
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                hintText: '10-digit mobile number',
                validator: (v) => v == null || v.trim().length < 8
                    ? 'Valid phone required'
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Age',
                      controller: _ageCtrl,
                      keyboardType: TextInputType.number,
                      hintText: 'e.g. 32',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Gender', style: textTheme.labelMedium),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _gender,
                          decoration: const InputDecoration(),
                          items: const <DropdownMenuItem<String>>[
                            DropdownMenuItem(value: 'MALE', child: Text('Male')),
                            DropdownMenuItem(
                              value: 'FEMALE',
                              child: Text('Female'),
                            ),
                            DropdownMenuItem(value: 'OTHER', child: Text('Other')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _gender = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Notes (Optional)',
                controller: _notesCtrl,
                hintText: 'Visit reason or priority notes',
              ),
              if (_submitError != null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _submitError!,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              CareSyncButton(
                label: 'Confirm Booking',
                icon: LucideIcons.calendarCheck,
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

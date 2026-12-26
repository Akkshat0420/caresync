import 'package:caresync_staff/app/router/app_routes.dart';
import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/caresync_scaffold.dart';
import 'package:caresync_staff/core/widgets/caresync_text_field.dart';
import 'package:caresync_staff/core/widgets/confirmation_sheet.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:caresync_staff/core/widgets/section_header.dart';
import 'package:caresync_staff/core/widgets/secure_pdf_viewer_page.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/domain/repositories/pharmacy_repository.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_dashboard_cubit.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_order_detail_cubit.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_order_detail_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

class _EditableDispenseItem {
  _EditableDispenseItem({
    required this.source,
  }) : quantityController = TextEditingController(text: '${source.quantity}');

  final PharmacyOrderItem source;
  final TextEditingController quantityController;

  void dispose() => quantityController.dispose();
}

/// Pharmacy order verification, atomic backend dispensing, GST billing, and Bill/Parcha PDF screen.
class PharmacyOrderDetailPage extends StatelessWidget {
  const PharmacyOrderDetailPage({
    super.key,
    required this.order,
  });

  final PharmacyOrder order;

  @override
  Widget build(BuildContext context) {
    List<MedicineInventoryItem> cachedStock = const <MedicineInventoryItem>[];
    try {
      cachedStock = context.read<PharmacyDashboardCubit>().state.inventory;
    } catch (_) {}

    return BlocProvider<PharmacyOrderDetailCubit>(
      create: (ctx) => PharmacyOrderDetailCubit(
        repository: ctx.read<PharmacyRepository>(),
        initialOrder: order,
        initialInventory: cachedStock,
      )..refreshInventory(),
      child: _PharmacyOrderDetailBody(initialOrder: order),
    );
  }
}

class _PharmacyOrderDetailBody extends StatefulWidget {
  const _PharmacyOrderDetailBody({required this.initialOrder});

  final PharmacyOrder initialOrder;

  @override
  State<_PharmacyOrderDetailBody> createState() =>
      _PharmacyOrderDetailBodyState();
}

class _PharmacyOrderDetailBodyState extends State<_PharmacyOrderDetailBody> {
  static const List<String> _paymentMethods = <String>['CASH', 'UPI', 'CARD'];

  late String _paymentMethod;
  late List<_EditableDispenseItem> _items;
  bool _showFullPhone = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final initialMethod = widget.initialOrder.paymentMethod?.toUpperCase();
    _paymentMethod =
        initialMethod != null && _paymentMethods.contains(initialMethod)
            ? initialMethod
            : 'CASH';
    _items = widget.initialOrder.items
        .map((i) => _EditableDispenseItem(source: i))
        .toList();
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  MedicineInventoryItem? _matchStock(
    PharmacyOrderItem item,
    List<MedicineInventoryItem> inventory,
  ) {
    if (item.medicineId != null) {
      for (final inv in inventory) {
        if (inv.id == item.medicineId) return inv;
      }
    }
    final target = item.name.trim().toLowerCase();
    for (final inv in inventory) {
      if (inv.name.trim().toLowerCase() == target) return inv;
    }
    return null;
  }

  Future<void> _confirmAndDispense(
    BuildContext context,
    PharmacyOrderDetailState state,
  ) async {
    setState(() => _validationError = null);

    if (_items.isEmpty) {
      setState(
        () => _validationError = 'Order has no medicine items to dispense.',
      );
      return;
    }

    final inputs = <DispenseItemInput>[];
    for (final row in _items) {
      final qty = int.tryParse(row.quantityController.text.trim());
      if (qty == null || qty < 1) {
        setState(
          () => _validationError =
              'Quantity for ${row.source.name} must be at least 1.',
        );
        return;
      }
      final matched = _matchStock(row.source, state.inventory);
      inputs.add(
        DispenseItemInput(
          name: row.source.name,
          medicineId: row.source.medicineId ?? matched?.id,
          quantity: qty,
        ),
      );
    }

    final confirmed = await ConfirmationSheet.show(
      context,
      title: 'Confirm Medicine Dispensing?',
      description:
          'Dispenses ${inputs.length} medicine(s) via $_paymentMethod. Pharmacy stock will be updated and a GST invoice recorded.',
      confirmLabel: 'Dispense Medicines',
    );
    if (!confirmed || !context.mounted) return;

    final updated = await context.read<PharmacyOrderDetailCubit>().dispenseOrder(
          DispenseOrderInput(
            paymentMethod: _paymentMethod,
            items: inputs,
          ),
        );
    if (updated != null && context.mounted) {
      _tryDashboardCubit(context)?.upsertOrder(updated);
    }
  }

  PharmacyDashboardCubit? _tryDashboardCubit(BuildContext context) {
    try {
      return context.read<PharmacyDashboardCubit>();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<PharmacyOrderDetailCubit, PharmacyOrderDetailState>(
      builder: (context, state) {
        final order = state.order;
        final phoneText = order.patientPhone == null
            ? 'Not on file'
            : (_showFullPhone
                ? order.patientPhone!
                : AppFormatters.maskPhone(order.patientPhone));

        return CareSyncScaffold(
          title: 'Rx Order #${order.id}',
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: <Widget>[
              CareSyncCard(
                backgroundColor: AppColors.deepMineral,
                borderColor: AppColors.deepMineral,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        AppStatusBadge(
                          label: order.status.toUpperCase(),
                          tone: order.isDispensed
                              ? StatusBadgeTone.success
                              : StatusBadgeTone.champagne,
                          showDot: true,
                        ),
                        if (order.paymentMethod != null)
                          AppStatusBadge(label: order.paymentMethod!),
                        if (order.totalAmount != null)
                          AppStatusBadge(
                            label: 'Total ${AppFormatters.formatInr(order.totalAmount, includeDecimals: true)}',
                            tone: StatusBadgeTone.forest,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      order.patientName,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Contact: $phoneText${order.doctorName != null ? " · ${order.doctorName}" : ""}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.warmIvory.withValues(alpha: 0.85),
                            ),
                          ),
                        ),
                        if (order.patientPhone != null)
                          IconButton(
                            tooltip: _showFullPhone
                                ? 'Mask phone'
                                : 'Reveal phone',
                            onPressed: () =>
                                setState(() => _showFullPhone = !_showFullPhone),
                            icon: Icon(
                              _showFullPhone
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                              color: AppColors.champagne,
                            ),
                          ),
                      ],
                    ),
                    if (order.gstAmount != null)
                      Text(
                        'Included GST: ${AppFormatters.formatInr(order.gstAmount, includeDecimals: true)}',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.champagne,
                        ),
                      ),
                  ],
                ),
              ),
              if (_validationError != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                ErrorStateView(
                  title: 'Check quantities',
                  message: _validationError!,
                ),
              ],
              if (state.actionError != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                ErrorStateView(
                  title: 'Dispense failed',
                  message: state.actionError!,
                ),
              ],
              if (state.dispenseSuccessMessage != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                CareSyncCard(
                  backgroundColor: AppColors.successSurface,
                  borderColor: const Color(0xFFBBD9CB),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.dispenseSuccessMessage!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.charcoal,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(
                title: 'Prescribed Medicines (${order.items.length})',
                subtitle: 'Stock matched against clinic pharmacy catalog',
              ),
              const SizedBox(height: AppSpacing.sm),
              ..._items.map((row) {
                final item = row.source;
                final stockMatch = _matchStock(item, state.inventory);
                final dosageMeta = <String>[
                  if (item.dosage != null) item.dosage!,
                  if (item.frequency != null) item.frequency!,
                  if (item.durationDays != null) '${item.durationDays}d',
                ].join(' · ');

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: CareSyncCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(item.name, style: textTheme.titleMedium),
                            ),
                            if (stockMatch != null)
                              AppStatusBadge(
                                label: 'Stock: ${stockMatch.stockQuantity}',
                                tone: stockMatch.isLowStock
                                    ? StatusBadgeTone.terracotta
                                    : StatusBadgeTone.success,
                              )
                            else
                              const AppStatusBadge(label: 'Qty Verified'),
                          ],
                        ),
                        if (dosageMeta.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(dosageMeta, style: textTheme.bodySmall),
                        ],
                        if (item.instructions != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            'Instructions: ${item.instructions}',
                            style: textTheme.labelSmall,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: item.unitPrice != null
                                  ? Text(
                                      'MRP ${AppFormatters.formatInr(item.unitPrice, includeDecimals: true)}'
                                      '${item.gstRate != null ? " (GST ${item.gstRate}%)" : ""}',
                                      style: textTheme.labelMedium,
                                    )
                                  : Text('Quantity', style: textTheme.labelMedium),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            if (order.isPending)
                              SizedBox(
                                width: 104,
                                child: CareSyncTextField(
                                  label: 'Dispense Qty',
                                  controller: row.quantityController,
                                  keyboardType: TextInputType.number,
                                ),
                              )
                            else
                              AppStatusBadge(
                                label: 'Dispensed: ${item.quantity}',
                                tone: StatusBadgeTone.forest,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (order.isPending) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                const SectionHeader(
                  title: 'Payment & Dispensing',
                  subtitle: 'Stock and GST totals are calculated automatically',
                ),
                const SizedBox(height: AppSpacing.xs),
                CareSyncCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Payment Method', style: textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: 8,
                        children: _paymentMethods.map((method) {
                          final selected = _paymentMethod == method;
                          return ChoiceChip(
                            label: Text(method),
                            selected: selected,
                            selectedColor: AppColors.deepMineral,
                            backgroundColor: AppColors.warmIvory,
                            side: const BorderSide(color: AppColors.border),
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: selected
                                  ? AppColors.white
                                  : AppColors.charcoal,
                            ),
                            onSelected: (_) =>
                                setState(() => _paymentMethod = method),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Note: Standard MRP and GST rates apply automatically for this order.',
                        style: textTheme.labelSmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      CareSyncButton(
                        label: 'Confirm & Dispense Medicines',
                        icon: LucideIcons.packageCheck,
                        isLoading: state.isDispensing,
                        onPressed: state.isDispensing
                            ? null
                            : () => _confirmAndDispense(context, state),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(
                title: 'Bills & Patient Dosage Sheets',
                subtitle: 'Official clinic invoice & patient dosage parcha',
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncButton(
                      label: 'GST Bill PDF',
                      icon: Icons.receipt_long_outlined,
                      variant: CareSyncButtonVariant.outline,
                      onPressed: () {
                        context.push(
                          AppRoutes.pdfViewer,
                          extra: PdfViewerArgs(
                            title: '${order.patientName} GST Bill',
                            endpointPath: ApiEndpoints.pharmacyBillPdf(order.id),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: CareSyncButton(
                      label: 'Dosage Parcha PDF',
                      icon: Icons.picture_as_pdf_outlined,
                      variant: CareSyncButtonVariant.secondary,
                      onPressed: () {
                        context.push(
                          AppRoutes.pdfViewer,
                          extra: PdfViewerArgs(
                            title: '${order.patientName} Dosage Parcha',
                            endpointPath:
                                ApiEndpoints.pharmacyParchaPdf(order.id),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

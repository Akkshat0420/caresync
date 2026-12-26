import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_text_field.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:flutter/material.dart';

/// Modal sheet for adding or updating clinic pharmacy inventory (`POST /api/v1/pharmacy/inventory`).
class SaveInventorySheet extends StatefulWidget {
  const SaveInventorySheet({
    super.key,
    this.existingItem,
    required this.onSubmit,
  });

  final MedicineInventoryItem? existingItem;
  final Future<bool> Function(SaveInventoryInput input) onSubmit;

  static Future<bool> show(
    BuildContext context, {
    MedicineInventoryItem? existingItem,
    required Future<bool> Function(SaveInventoryInput input) onSubmit,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (_) => SaveInventorySheet(
        existingItem: existingItem,
        onSubmit: onSubmit,
      ),
    );
    return result ?? false;
  }

  @override
  State<SaveInventorySheet> createState() => _SaveInventorySheetState();
}

class _SaveInventorySheetState extends State<SaveInventorySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _genericCtrl;
  late final TextEditingController _batchCtrl;
  late final TextEditingController _expiryCtrl;
  late final TextEditingController _hsnCtrl;
  late final TextEditingController _gstCtrl;
  late final TextEditingController _mrpCtrl;
  late final TextEditingController _purchaseCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _reorderCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existingItem;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _genericCtrl = TextEditingController(text: e?.genericName ?? '');
    _batchCtrl = TextEditingController(text: e?.batchNumber ?? '');
    _expiryCtrl = TextEditingController(text: e?.expiryDate ?? '');
    _hsnCtrl = TextEditingController(text: e?.hsnCode ?? '');
    _gstCtrl = TextEditingController(
      text: e?.gstRate != null ? '${e!.gstRate}' : '12',
    );
    _mrpCtrl = TextEditingController(text: e != null ? '${e.mrp}' : '');
    _purchaseCtrl =
        TextEditingController(text: e != null ? '${e.purchasePrice}' : '');
    _stockCtrl =
        TextEditingController(text: e != null ? '${e.stockQuantity}' : '');
    _reorderCtrl = TextEditingController(
      text: e?.reorderLevel != null ? '${e!.reorderLevel}' : '10',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _genericCtrl.dispose();
    _batchCtrl.dispose();
    _expiryCtrl.dispose();
    _hsnCtrl.dispose();
    _gstCtrl.dispose();
    _mrpCtrl.dispose();
    _purchaseCtrl.dispose();
    _stockCtrl.dispose();
    _reorderCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final input = SaveInventoryInput(
      name: _nameCtrl.text.trim(),
      genericName: _genericCtrl.text.trim().isEmpty
          ? null
          : _genericCtrl.text.trim(),
      batchNumber:
          _batchCtrl.text.trim().isEmpty ? null : _batchCtrl.text.trim(),
      expiryDate:
          _expiryCtrl.text.trim().isEmpty ? null : _expiryCtrl.text.trim(),
      hsnCode: _hsnCtrl.text.trim().isEmpty ? null : _hsnCtrl.text.trim(),
      gstRate: double.tryParse(_gstCtrl.text.trim()),
      mrp: double.parse(_mrpCtrl.text.trim()),
      purchasePrice: double.parse(_purchaseCtrl.text.trim()),
      stockQuantity: int.parse(_stockCtrl.text.trim()),
      reorderLevel: int.tryParse(_reorderCtrl.text.trim()),
    );

    final ok = await widget.onSubmit(input);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
              Text(
                widget.existingItem == null
                    ? 'Add Medicine Stock'
                    : 'Update Medicine Stock',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              CareSyncTextField(
                label: 'Medicine Name *',
                controller: _nameCtrl,
                hintText: 'Paracetamol 650mg',
                validator: (v) {
                  if ((v?.trim().length ?? 0) < 2) {
                    return 'Medicine name is required.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Generic Name',
                controller: _genericCtrl,
                hintText: 'Acetaminophen',
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncTextField(
                      label: 'MRP (INR) *',
                      controller: _mrpCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final parsed = double.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'MRP > 0';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Purchase Price *',
                      controller: _purchaseCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final parsed = double.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Price >= 0';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Stock Quantity *',
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final parsed = int.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Qty >= 0';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Reorder Level',
                      controller: _reorderCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Batch Number',
                      controller: _batchCtrl,
                      hintText: 'PCM-2026A',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Expiry Date',
                      controller: _expiryCtrl,
                      hintText: '2027-12-31',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncTextField(
                      label: 'HSN Code',
                      controller: _hsnCtrl,
                      hintText: '3004',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: CareSyncTextField(
                      label: 'GST Rate (%)',
                      controller: _gstCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              CareSyncButton(
                label: 'Save Medicine Inventory',
                icon: Icons.save_outlined,
                isLoading: _saving,
                onPressed: _saving ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

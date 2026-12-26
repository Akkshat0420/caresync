import 'package:equatable/equatable.dart';

class MedicineInventoryItem extends Equatable {
  const MedicineInventoryItem({
    required this.id,
    required this.name,
    required this.mrp,
    required this.purchasePrice,
    required this.stockQuantity,
    required this.isLowStock,
    this.genericName,
    this.batchNumber,
    this.expiryDate,
    this.hsnCode,
    this.gstRate,
    this.reorderLevel,
  });

  final String id;
  final String name;
  final String? genericName;
  final String? batchNumber;
  final String? expiryDate;
  final String? hsnCode;
  final double? gstRate;
  final double mrp;
  final double purchasePrice;
  final int stockQuantity;
  final int? reorderLevel;
  final bool isLowStock;

  @override
  List<Object?> get props => [
        id,
        name,
        genericName,
        batchNumber,
        expiryDate,
        hsnCode,
        gstRate,
        mrp,
        purchasePrice,
        stockQuantity,
        reorderLevel,
        isLowStock,
      ];
}

class SaveInventoryInput extends Equatable {
  const SaveInventoryInput({
    required this.name,
    required this.mrp,
    required this.purchasePrice,
    required this.stockQuantity,
    this.genericName,
    this.batchNumber,
    this.expiryDate,
    this.hsnCode,
    this.gstRate,
    this.reorderLevel,
  });

  final String name;
  final String? genericName;
  final String? batchNumber;
  final String? expiryDate;
  final String? hsnCode;
  final double? gstRate;
  final double mrp;
  final double purchasePrice;
  final int stockQuantity;
  final int? reorderLevel;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name.trim(),
        if (genericName != null && genericName!.trim().isNotEmpty)
          'genericName': genericName!.trim(),
        if (batchNumber != null && batchNumber!.trim().isNotEmpty)
          'batchNumber': batchNumber!.trim(),
        if (expiryDate != null && expiryDate!.trim().isNotEmpty)
          'expiryDate': expiryDate!.trim(),
        if (hsnCode != null && hsnCode!.trim().isNotEmpty)
          'hsnCode': hsnCode!.trim(),
        if (gstRate != null) 'gstRate': gstRate,
        'mrp': mrp,
        'purchasePrice': purchasePrice,
        'stockQuantity': stockQuantity,
        if (reorderLevel != null) 'reorderLevel': reorderLevel,
      };

  @override
  List<Object?> get props => [
        name,
        genericName,
        batchNumber,
        expiryDate,
        hsnCode,
        gstRate,
        mrp,
        purchasePrice,
        stockQuantity,
        reorderLevel,
      ];
}

class PharmacyOrderItem extends Equatable {
  const PharmacyOrderItem({
    required this.name,
    required this.quantity,
    this.medicineId,
    this.dosage,
    this.frequency,
    this.durationDays,
    this.instructions,
    this.unitPrice,
    this.gstRate,
  });

  final String? medicineId;
  final String name;
  final String? dosage;
  final String? frequency;
  final int? durationDays;
  final int quantity;
  final String? instructions;
  final double? unitPrice;
  final double? gstRate;

  @override
  List<Object?> get props => [
        medicineId,
        name,
        dosage,
        frequency,
        durationDays,
        quantity,
        instructions,
        unitPrice,
        gstRate,
      ];
}

class PharmacyOrder extends Equatable {
  const PharmacyOrder({
    required this.id,
    required this.patientName,
    required this.status,
    required this.items,
    this.prescriptionId,
    this.appointmentId,
    this.patientPhone,
    this.doctorName,
    this.totalAmount,
    this.gstAmount,
    this.paymentMethod,
    this.createdAt,
    this.dispensedAt,
  });

  final String id;
  final String? prescriptionId;
  final String? appointmentId;
  final String patientName;
  final String? patientPhone;
  final String? doctorName;
  final String status;
  final List<PharmacyOrderItem> items;
  final double? totalAmount;
  final double? gstAmount;
  final String? paymentMethod;
  final String? createdAt;
  final String? dispensedAt;

  bool get isPending => status.toUpperCase() == 'PENDING';
  bool get isDispensed => status.toUpperCase() == 'DISPENSED';

  @override
  List<Object?> get props => [
        id,
        prescriptionId,
        appointmentId,
        patientName,
        patientPhone,
        doctorName,
        status,
        items,
        totalAmount,
        gstAmount,
        paymentMethod,
        createdAt,
        dispensedAt,
      ];
}

class DispenseItemInput extends Equatable {
  const DispenseItemInput({
    required this.name,
    required this.quantity,
    this.medicineId,
  });

  final String name;
  final String? medicineId;
  final int quantity;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name.trim(),
        if (medicineId != null && medicineId!.trim().isNotEmpty)
          'medicineId': medicineId!.trim(),
        'quantity': quantity,
      };

  @override
  List<Object?> get props => [name, medicineId, quantity];
}

class DispenseOrderInput extends Equatable {
  const DispenseOrderInput({
    required this.paymentMethod,
    required this.items,
  });

  final String paymentMethod;
  final List<DispenseItemInput> items;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'paymentMethod': paymentMethod,
        'items': items.map((i) => i.toJson()).toList(),
      };

  @override
  List<Object?> get props => [paymentMethod, items];
}

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';

class ReceptionRemoteDataSource {
  const ReceptionRemoteDataSource({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<DoctorOption>> fetchDoctors() async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.authUsers,
      queryParameters: const <String, dynamic>{'role': 'DOCTOR'},
    );
    return ResponseNormalizer.extractList(
      payload,
      const <String>['users', 'staff', 'items'],
    ).map(_parseDoctor).whereType<DoctorOption>().toList();
  }

  Future<List<ReceptionAppointment>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
    String? patientPhone,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.appointments,
      queryParameters: <String, dynamic>{
        'doctorId': doctorId,
        'date': date,
        'status': status,
        'patientPhone': patientPhone,
      },
    );
    return ResponseNormalizer.extractList(
      payload,
      const <String>['appointments', 'items'],
    ).map(_parseAppointment).whereType<ReceptionAppointment>().toList();
  }

  Future<List<AppointmentSlotOption>> fetchAvailableSlots({
    required String doctorId,
    required String date,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.appointmentSlots,
      queryParameters: <String, dynamic>{'doctorId': doctorId, 'date': date},
    );
    return ResponseNormalizer.extractList(
      payload,
      const <String>['slots', 'availableSlots', 'items'],
    ).map(_parseSlot).whereType<AppointmentSlotOption>().toList();
  }

  Future<ReceptionLiveQueueSnapshot?> fetchLiveQueue({
    required String doctorId,
    String? date,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.liveQueue,
      queryParameters: <String, dynamic>{'doctorId': doctorId, 'date': date},
    );
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final rec = ResponseNormalizer.asMap(unwrapped);
    if (rec == null) return null;

    final rawQueue = ResponseNormalizer.extractList(
      payload,
      const <String>['queue', 'waitingQueue', 'arrivedQueue', 'items'],
    );
    final entries = rawQueue
        .map(_parseAppointment)
        .whereType<ReceptionAppointment>()
        .toList();

    final inConsultMap = ResponseNormalizer.asMap(rec['inConsultation']);
    final rawToken = rec['currentToken'] ?? inConsultMap?['tokenNumber'];

    return ReceptionLiveQueueSnapshot(
      doctorId: doctorId,
      date: ResponseNormalizer.readString(rec, const ['date']) ?? date,
      currentToken: rawToken?.toString(),
      waitingCount: ResponseNormalizer.readNum(
            rec,
            const <String>['waitingCount', 'pendingCount'],
          )?.toInt() ??
          entries.length,
      estimatedWaitMinutes: ResponseNormalizer.readNum(
        rec,
        const <String>['estimatedWaitMinutes', 'estimatedWaitTime'],
      )?.toInt(),
      entries: entries,
    );
  }

  Future<ReceptionAppointment?> bookAppointment(
    BookAppointmentInput input,
  ) async {
    final payload = await _apiClient.post<dynamic>(
      ApiEndpoints.appointments,
      data: input.toJson(),
    );
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final root = ResponseNormalizer.asMap(unwrapped);
    final candidate =
        root != null && ResponseNormalizer.asMap(root['appointment']) != null
            ? ResponseNormalizer.asMap(root['appointment'])!
            : root;
    return _parseAppointment(candidate);
  }

  Future<void> cancelAppointment(String appointmentId) async {
    await _apiClient.patch<dynamic>(
      ApiEndpoints.cancelAppointment(appointmentId),
    );
  }

  Future<QrCheckInOutcome> submitQrCheckIn(QrCheckInInput input) async {
    final payload = await _apiClient.post<dynamic>(
      ApiEndpoints.checkInQr,
      data: input.toJson(),
    );
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final root = ResponseNormalizer.asMap(unwrapped) ?? const <String, dynamic>{};
    final appt = ResponseNormalizer.asMap(root['appointment']) ?? root;

    return QrCheckInOutcome(
      message: ResponseNormalizer.readString(root, const ['message']) ??
          'Patient checked in successfully.',
      appointmentId: ResponseNormalizer.readString(
        appt,
        const ['appointmentId', 'id', '_id'],
      ),
      tokenNumber: appt['tokenNumber']?.toString(),
      status: ResponseNormalizer.readString(appt, const ['status']) ?? 'ARRIVED',
      estimatedWaitMinutes: ResponseNormalizer.readNum(
        root,
        const ['estimatedWaitMinutes', 'estimatedWaitTime'],
      )?.toInt(),
    );
  }

  Future<List<BillingTransactionItem>> fetchTransactions({
    String? paymentStatus,
    String? referenceType,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.billingTransactions,
      queryParameters: <String, dynamic>{
        'paymentStatus': paymentStatus,
        'referenceType': referenceType,
      },
    );
    return ResponseNormalizer.extractList(
      payload,
      const <String>['transactions', 'items'],
    ).map(_parseTransaction).whereType<BillingTransactionItem>().toList();
  }

  Future<CreatedPaymentOutcome> createPayment(CreatePaymentInput input) async {
    final payload = await _apiClient.post<dynamic>(
      ApiEndpoints.billingPayments,
      data: input.toJson(),
    );
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final root = ResponseNormalizer.asMap(unwrapped) ?? const <String, dynamic>{};
    final paymentRec = ResponseNormalizer.asMap(root['payment']) ??
        ResponseNormalizer.asMap(root['transaction']) ??
        root;

    return CreatedPaymentOutcome(
      id: ResponseNormalizer.readString(
            paymentRec,
            const ['id', '_id', 'transactionId', 'paymentId'],
          ) ??
          'pending',
      referenceType: ResponseNormalizer.readString(
            paymentRec,
            const ['referenceType'],
          ) ??
          input.referenceType,
      referenceId: ResponseNormalizer.readString(
            paymentRec,
            const ['referenceId'],
          ) ??
          input.referenceId,
      patientName: ResponseNormalizer.readString(
            paymentRec,
            const ['patientName'],
          ) ??
          input.patientName,
      patientPhone: ResponseNormalizer.readString(
            paymentRec,
            const ['patientPhone'],
          ) ??
          input.patientPhone,
      amount: ResponseNormalizer.readNum(
            paymentRec,
            const ['amount', 'totalAmount'],
          ) ??
          input.amount,
      paymentMethod: ResponseNormalizer.readString(
            paymentRec,
            const ['paymentMethod'],
          ) ??
          input.paymentMethod,
      paymentStatus: ResponseNormalizer.readString(
            paymentRec,
            const ['paymentStatus', 'status'],
          ) ??
          'PENDING',
      gateway:
          ResponseNormalizer.readString(paymentRec, const ['gateway']) ??
              input.gateway,
      upiQrDataUrl:
          _extractQrDataUrl(paymentRec) ?? _extractQrDataUrl(root),
      upiQrPayload:
          _extractQrPayload(paymentRec) ?? _extractQrPayload(root),
    );
  }

  static DoctorOption? _parseDoctor(dynamic raw) {
    final rec = ResponseNormalizer.asMap(raw);
    if (rec == null) return null;
    final id = ResponseNormalizer.readString(rec, const ['id', '_id', 'userId']);
    final name = ResponseNormalizer.readString(rec, const ['name']);
    if (id == null || name == null) return null;
    final statusStr = ResponseNormalizer.readString(rec, const ['status']);
    final active = ResponseNormalizer.readBool(rec, const ['isActive', 'active']) ??
        (statusStr == null || statusStr.toUpperCase() == 'ACTIVE');
    return DoctorOption(
      id: id,
      name: name,
      specialization:
          ResponseNormalizer.readString(rec, const ['specialization']),
      isActive: active,
    );
  }

  static AppointmentSlotOption? _parseSlot(dynamic raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return AppointmentSlotOption(slotTime: raw.trim(), available: true);
    }
    final rec = ResponseNormalizer.asMap(raw);
    if (rec == null) return null;
    final slotTime =
        ResponseNormalizer.readString(rec, const ['slotTime', 'time', 'slot']);
    if (slotTime == null) return null;

    final remaining = ResponseNormalizer.readNum(
      rec,
      const ['remainingCapacity', 'remaining', 'availableSpots'],
    )?.toInt();
    final isBooked =
        ResponseNormalizer.readBool(rec, const ['isBooked', 'booked', 'full']);
    final explicitAvail =
        ResponseNormalizer.readBool(rec, const ['available', 'isAvailable']);
    final available = explicitAvail ??
        (isBooked != null
            ? !isBooked
            : (remaining != null ? remaining > 0 : true));

    return AppointmentSlotOption(
      slotTime: slotTime,
      available: available,
      remainingCapacity: remaining,
      bookedCount:
          ResponseNormalizer.readNum(rec, const ['bookedCount', 'booked'])
              ?.toInt(),
      maxPatientsPerSlot: ResponseNormalizer.readNum(
        rec,
        const ['maxPatientsPerSlot', 'capacity'],
      )?.toInt(),
    );
  }

  static ReceptionAppointment? _parseAppointment(dynamic raw) {
    final rec = ResponseNormalizer.asMap(raw);
    if (rec == null) return null;
    final id =
        ResponseNormalizer.readString(rec, const ['id', '_id', 'appointmentId']);
    final patientName =
        ResponseNormalizer.readString(rec, const ['patientName']) ?? 'Patient';
    if (id == null) return null;

    final doctorObj = ResponseNormalizer.asMap(rec['doctor']);
    return ReceptionAppointment(
      id: id,
      doctorId: ResponseNormalizer.readString(rec, const ['doctorId']) ??
          (doctorObj != null
              ? ResponseNormalizer.readString(doctorObj, const ['id', '_id'])
              : null),
      doctorName: ResponseNormalizer.readString(rec, const ['doctorName']) ??
          (doctorObj != null
              ? ResponseNormalizer.readString(doctorObj, const ['name'])
              : null),
      patientName: patientName,
      patientPhone: ResponseNormalizer.readString(rec, const ['patientPhone']),
      patientAge:
          ResponseNormalizer.readNum(rec, const ['patientAge'])?.toInt(),
      patientGender:
          ResponseNormalizer.readString(rec, const ['patientGender']),
      appointmentDate:
          ResponseNormalizer.readString(rec, const ['appointmentDate', 'date']),
      slotTime: ResponseNormalizer.readString(rec, const ['slotTime']),
      tokenNumber: rec['tokenNumber']?.toString(),
      status: ResponseNormalizer.readString(rec, const ['status']) ?? 'BOOKED',
      source: ResponseNormalizer.readString(rec, const ['source']),
      notes: ResponseNormalizer.readString(rec, const ['notes']),
    );
  }

  static BillingTransactionItem? _parseTransaction(dynamic raw) {
    final rec = ResponseNormalizer.asMap(raw);
    if (rec == null) return null;
    final id = ResponseNormalizer.readString(
      rec,
      const ['id', '_id', 'transactionId'],
    );
    if (id == null) return null;
    return BillingTransactionItem(
      id: id,
      referenceType: ResponseNormalizer.readString(
            rec,
            const ['referenceType'],
          ) ??
          'CONSULTATION',
      referenceId: ResponseNormalizer.readString(rec, const ['referenceId']),
      patientName: ResponseNormalizer.readString(rec, const ['patientName']),
      patientPhone: ResponseNormalizer.readString(rec, const ['patientPhone']),
      amount: ResponseNormalizer.readNum(
            rec,
            const ['amount', 'totalAmount'],
          ) ??
          0,
      gstAmount: ResponseNormalizer.readNum(rec, const ['gstAmount']),
      paymentMethod:
          ResponseNormalizer.readString(rec, const ['paymentMethod']),
      paymentStatus: ResponseNormalizer.readString(
            rec,
            const ['paymentStatus', 'status'],
          ) ??
          'PENDING',
      gateway: ResponseNormalizer.readString(rec, const ['gateway']),
      createdAt: ResponseNormalizer.readString(rec, const ['createdAt']),
    );
  }

  static String? _extractQrDataUrl(Map<String, dynamic> rec) {
    final upiQr = ResponseNormalizer.asMap(rec['upiQr']);
    final qr = ResponseNormalizer.asMap(rec['qr']);
    return ResponseNormalizer.readString(
          rec,
          const ['upiQrDataUrl', 'qrDataUrl', 'qrCodeDataUrl', 'qrImage'],
        ) ??
        (upiQr != null
            ? ResponseNormalizer.readString(
                upiQr,
                const ['dataUrl', 'qrDataUrl', 'image'],
              )
            : null) ??
        (qr != null
            ? ResponseNormalizer.readString(qr, const ['dataUrl', 'image'])
            : null);
  }

  static String? _extractQrPayload(Map<String, dynamic> rec) {
    final upiQr = ResponseNormalizer.asMap(rec['upiQr']);
    final qr = ResponseNormalizer.asMap(rec['qr']);
    return ResponseNormalizer.readString(
          rec,
          const ['upiQrPayload', 'upiPayload', 'upiUri', 'qrPayload', 'upiLink'],
        ) ??
        (upiQr != null
            ? ResponseNormalizer.readString(
                upiQr,
                const ['payload', 'uri', 'upiUri'],
              )
            : null) ??
        (qr != null
            ? ResponseNormalizer.readString(qr, const ['payload', 'uri'])
            : null);
  }
}

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';

class DoctorRemoteDataSource {
  const DoctorRemoteDataSource({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<DoctorQueuePatient>> fetchDoctorQueue({
    String? doctorId,
    String? date,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.prescriptionQueue,
      queryParameters: <String, dynamic>{
        'doctorId': doctorId,
        'date': date,
      },
    );
    return ResponseNormalizer.extractList(
      payload,
      const <String>['queue', 'patients', 'appointments', 'items'],
    ).map(_parseQueuePatient).whereType<DoctorQueuePatient>().toList();
  }

  Future<List<DoctorQueuePatient>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.appointments,
      queryParameters: <String, dynamic>{
        'doctorId': doctorId,
        'date': date,
        'status': status,
      },
    );
    return ResponseNormalizer.extractList(
      payload,
      const <String>['appointments', 'items'],
    ).map(_parseQueuePatient).whereType<DoctorQueuePatient>().toList();
  }

  Future<LiveQueueSummary?> fetchLiveQueue({
    required String doctorId,
    String? date,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.liveQueue,
      queryParameters: <String, dynamic>{
        'doctorId': doctorId,
        'date': date,
      },
    );
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final rec = ResponseNormalizer.asMap(unwrapped);
    if (rec == null) return null;

    final queue = ResponseNormalizer.extractList(
      payload,
      const <String>['queue', 'waitingQueue', 'arrivedQueue', 'items'],
    );
    final inConsultMap = ResponseNormalizer.asMap(rec['inConsultation']);

    final rawToken = rec['currentToken'] ?? inConsultMap?['tokenNumber'];
    final currentToken = rawToken?.toString();

    return LiveQueueSummary(
      doctorId: doctorId,
      date: ResponseNormalizer.readString(rec, const ['date']) ?? date,
      currentToken: currentToken,
      waitingCount: ResponseNormalizer.readNum(
            rec,
            const <String>['waitingCount', 'pendingCount'],
          )?.toInt() ??
          queue.length,
      estimatedWaitMinutes: ResponseNormalizer.readNum(
        rec,
        const <String>['estimatedWaitMinutes', 'estimatedWaitTime'],
      )?.toInt(),
      avgPaceMinutes: ResponseNormalizer.readNum(
        rec,
        const <String>['avgPaceMinutes', 'avgConsultationMinutes'],
      )?.toInt(),
    );
  }

  Future<void> startConsultation(String appointmentId) async {
    await _apiClient.patch<dynamic>(
      ApiEndpoints.startAppointment(appointmentId),
    );
  }

  Future<void> completeConsultation(String appointmentId) async {
    await _apiClient.patch<dynamic>(
      ApiEndpoints.completeAppointment(appointmentId),
    );
  }

  Future<ParsedVoicePrescription> parseVoiceTranscript(String transcript) async {
    final payload = await _apiClient.post<dynamic>(
      ApiEndpoints.parseVoice,
      data: <String, dynamic>{'transcript': transcript.trim()},
    );
    final root = ResponseNormalizer.unwrapEnvelope(payload);
    final rootMap = ResponseNormalizer.asMap(root) ?? const <String, dynamic>{};
    final rec = ResponseNormalizer.asMap(rootMap['parsed']) ?? rootMap;

    return ParsedVoicePrescription(
      chiefComplaints: _readStringList(rec['chiefComplaints']),
      diagnosis: ResponseNormalizer.readString(rec, const ['diagnosis']),
      vitals: _parseVitals(rec['vitals']),
      medicines: _parseMedicines(rec['medicines']),
      labTests: _parseLabTests(rec['labTests']),
      notes: ResponseNormalizer.readString(rec, const ['notes']),
    );
  }

  Future<PrescriptionRecord?> createPrescription(
    CreatePrescriptionPayload body,
  ) async {
    final payload = await _apiClient.post<dynamic>(
      ApiEndpoints.prescriptions,
      data: body.toJson(),
    );
    final root = ResponseNormalizer.unwrapEnvelope(payload);
    final map = ResponseNormalizer.asMap(root);
    final candidate =
        map != null && ResponseNormalizer.asMap(map['prescription']) != null
            ? ResponseNormalizer.asMap(map['prescription'])!
            : map;
    return _parsePrescriptionRecord(candidate);
  }

  Future<List<PrescriptionRecord>> fetchPrescriptions({
    String? doctorId,
    String? patientPhone,
  }) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.prescriptions,
      queryParameters: <String, dynamic>{
        'doctorId': doctorId,
        'patientPhone': patientPhone,
      },
    );
    return ResponseNormalizer.extractList(
      payload,
      const <String>['prescriptions', 'items'],
    ).map(_parsePrescriptionRecord).whereType<PrescriptionRecord>().toList();
  }

  Future<List<MedicineSuggestion>> searchMedicines(String search) async {
    if (search.trim().length < 2) return const <MedicineSuggestion>[];
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.pharmacyInventory,
      queryParameters: <String, dynamic>{'search': search.trim()},
    );
    final list = ResponseNormalizer.extractList(
      payload,
      const <String>['items', 'inventory', 'medicines'],
    );
    final out = <MedicineSuggestion>[];
    for (final raw in list) {
      final map = ResponseNormalizer.asMap(raw);
      if (map == null) continue;
      final name = ResponseNormalizer.readString(map, const ['name']);
      final id = ResponseNormalizer.readString(map, const ['id', '_id']) ?? name;
      if (id == null || name == null) continue;
      out.add(
        MedicineSuggestion(
          id: id,
          name: name,
          genericName: ResponseNormalizer.readString(map, const ['genericName']),
          stockQuantity: ResponseNormalizer.readNum(
            map,
            const <String>['stockQuantity', 'stock'],
          )?.toInt(),
        ),
      );
    }
    return out;
  }

  Future<List<PatientLabReportOrder>> fetchPathologyOrders() async {
    final payload = await _apiClient.get<dynamic>(ApiEndpoints.pathologyOrders);
    final list = ResponseNormalizer.extractList(
      payload,
      const <String>['orders', 'labOrders', 'items'],
    );
    final out = <PatientLabReportOrder>[];
    for (final raw in list) {
      final map = ResponseNormalizer.asMap(raw);
      if (map == null) continue;
      final id = ResponseNormalizer.readString(
        map,
        const <String>['id', '_id', 'orderId'],
      );
      if (id == null) continue;
      final apptMap = ResponseNormalizer.asMap(map['appointment']);
      final rawTests = map['tests'] ?? map['labTests'];
      final tests = <PatientLabTestSummary>[];
      if (rawTests is List) {
        for (final t in rawTests) {
          if (t is String && t.trim().isNotEmpty) {
            tests.add(
              PatientLabTestSummary(
                testName: t.trim(),
                status: 'PENDING',
                isAbnormal: false,
              ),
            );
          } else {
            final tMap = ResponseNormalizer.asMap(t);
            if (tMap == null) continue;
            final testName = ResponseNormalizer.readString(
              tMap,
              const <String>['testName', 'name'],
            );
            if (testName == null) continue;
            tests.add(
              PatientLabTestSummary(
                testName: testName,
                status: ResponseNormalizer.readString(tMap, const ['status']) ??
                    'PENDING',
                isAbnormal: ResponseNormalizer.readBool(
                      tMap,
                      const <String>['isAbnormal', 'abnormal'],
                    ) ??
                    false,
                resultValue: ResponseNormalizer.readString(
                  tMap,
                  const <String>['resultValue', 'value'],
                ),
                referenceRange:
                    ResponseNormalizer.readString(tMap, const ['referenceRange']),
                urgency: ResponseNormalizer.readString(tMap, const ['urgency']),
              ),
            );
          }
        }
      }

      final reportUrl = ResponseNormalizer.readString(
        map,
        const <String>['reportUrl', 'reportPath'],
      );
      final reportFilename = ResponseNormalizer.readString(
            map,
            const <String>['reportFilename', 'reportFile'],
          ) ??
          _extractFilename(reportUrl);

      final hasAbnormal = ResponseNormalizer.readBool(
            map,
            const <String>['hasAbnormal', 'isAbnormal'],
          ) ??
          tests.any((t) => t.isAbnormal);

      out.add(
        PatientLabReportOrder(
          id: id,
          appointmentId: ResponseNormalizer.readString(
                map,
                const <String>['appointmentId'],
              ) ??
              (apptMap != null
                  ? ResponseNormalizer.readString(apptMap, const ['id', '_id'])
                  : null),
          patientName: ResponseNormalizer.readString(
                map,
                const <String>['patientName'],
              ) ??
              (apptMap != null
                  ? ResponseNormalizer.readString(apptMap, const ['patientName'])
                  : null) ??
              'Patient',
          patientPhone: ResponseNormalizer.readString(
                map,
                const <String>['patientPhone'],
              ) ??
              (apptMap != null
                  ? ResponseNormalizer.readString(apptMap, const ['patientPhone'])
                  : null),
          overallStatus: ResponseNormalizer.readString(
                map,
                const <String>['overallStatus', 'status'],
              ) ??
              'PENDING',
          hasAbnormal: hasAbnormal,
          tests: tests,
          reportFilename: reportFilename,
          createdAt: ResponseNormalizer.readString(map, const ['createdAt']),
        ),
      );
    }
    return out;
  }

  static DoctorQueuePatient? _parseQueuePatient(Object? raw) {
    final map = ResponseNormalizer.asMap(raw);
    if (map == null) return null;
    final apptId = ResponseNormalizer.readString(
      map,
      const <String>['appointmentId', 'id', '_id'],
    );
    final name = ResponseNormalizer.readString(map, const ['patientName']);
    if (apptId == null || name == null) return null;

    final rawToken = map['tokenNumber'];
    final doctorMap = ResponseNormalizer.asMap(map['doctor']);

    return DoctorQueuePatient(
      appointmentId: apptId,
      doctorId: ResponseNormalizer.readString(map, const ['doctorId']) ??
          (doctorMap != null
              ? ResponseNormalizer.readString(doctorMap, const ['id', '_id'])
              : null),
      patientName: name,
      patientPhone: ResponseNormalizer.readString(map, const ['patientPhone']),
      patientAge:
          ResponseNormalizer.readNum(map, const ['patientAge'])?.toInt(),
      patientGender: ResponseNormalizer.readString(map, const ['patientGender']),
      tokenNumber: rawToken?.toString(),
      slotTime: ResponseNormalizer.readString(map, const ['slotTime']),
      appointmentDate: ResponseNormalizer.readString(
        map,
        const <String>['appointmentDate', 'date'],
      ),
      status: ResponseNormalizer.readString(map, const ['status']) ?? 'ARRIVED',
      source: ResponseNormalizer.readString(map, const ['source']),
      notes: ResponseNormalizer.readString(map, const ['notes']),
    );
  }

  static PrescriptionRecord? _parsePrescriptionRecord(Object? raw) {
    final map = ResponseNormalizer.asMap(raw);
    if (map == null) return null;
    final id = ResponseNormalizer.readString(
      map,
      const <String>['id', '_id', 'prescriptionId'],
    );
    if (id == null) return null;
    final apptMap = ResponseNormalizer.asMap(map['appointment']);
    final docMap = ResponseNormalizer.asMap(map['doctor']);

    return PrescriptionRecord(
      id: id,
      appointmentId:
          ResponseNormalizer.readString(map, const ['appointmentId']) ??
              (apptMap != null
                  ? ResponseNormalizer.readString(apptMap, const ['id', '_id'])
                  : null),
      doctorId: ResponseNormalizer.readString(map, const ['doctorId']) ??
          (docMap != null
              ? ResponseNormalizer.readString(docMap, const ['id', '_id'])
              : null),
      doctorName: ResponseNormalizer.readString(map, const ['doctorName']) ??
          (docMap != null
              ? ResponseNormalizer.readString(docMap, const ['name'])
              : null),
      patientName: ResponseNormalizer.readString(map, const ['patientName']) ??
          (apptMap != null
              ? ResponseNormalizer.readString(apptMap, const ['patientName'])
              : null),
      patientPhone:
          ResponseNormalizer.readString(map, const ['patientPhone']) ??
              (apptMap != null
                  ? ResponseNormalizer.readString(
                      apptMap,
                      const ['patientPhone'],
                    )
                  : null),
      chiefComplaints: _readStringList(map['chiefComplaints']),
      diagnosis: ResponseNormalizer.readString(map, const ['diagnosis']),
      vitals: _parseVitals(map['vitals']),
      medicines: _parseMedicines(map['medicines']),
      labTests: _parseLabTests(map['labTests']),
      voiceTranscript:
          ResponseNormalizer.readString(map, const ['voiceTranscript']),
      followUpDays:
          ResponseNormalizer.readNum(map, const ['followUpDays'])?.toInt(),
      notes: ResponseNormalizer.readString(map, const ['notes']),
      createdAt: ResponseNormalizer.readString(map, const ['createdAt']),
    );
  }

  static PrescriptionVitals? _parseVitals(Object? raw) {
    final map = ResponseNormalizer.asMap(raw);
    if (map == null) return null;
    final vitals = PrescriptionVitals(
      bp: ResponseNormalizer.readString(map, const ['bp']),
      temperature: ResponseNormalizer.readString(map, const ['temperature']),
      pulse: ResponseNormalizer.readString(map, const ['pulse']),
      weightKg: ResponseNormalizer.readNum(map, const ['weightKg'])?.toDouble(),
    );
    return vitals.isEmpty ? null : vitals;
  }

  static List<PrescriptionMedicine> _parseMedicines(Object? raw) {
    if (raw is! List) return const <PrescriptionMedicine>[];
    final out = <PrescriptionMedicine>[];
    for (final item in raw) {
      if (item is String && item.trim().isNotEmpty) {
        out.add(PrescriptionMedicine(name: item.trim()));
        continue;
      }
      final map = ResponseNormalizer.asMap(item);
      if (map == null) continue;
      final name = ResponseNormalizer.readString(
        map,
        const <String>['name', 'medicineName'],
      );
      if (name == null) continue;
      out.add(
        PrescriptionMedicine(
          name: name,
          dosage: ResponseNormalizer.readString(map, const ['dosage']),
          frequency: ResponseNormalizer.readString(map, const ['frequency']),
          durationDays:
              ResponseNormalizer.readNum(map, const ['durationDays'])?.toInt(),
          quantity:
              ResponseNormalizer.readNum(map, const ['quantity'])?.toInt(),
          instructions:
              ResponseNormalizer.readString(map, const ['instructions']),
        ),
      );
    }
    return out;
  }

  static List<PrescriptionLabTest> _parseLabTests(Object? raw) {
    if (raw is! List) return const <PrescriptionLabTest>[];
    final out = <PrescriptionLabTest>[];
    for (final item in raw) {
      if (item is String && item.trim().isNotEmpty) {
        out.add(PrescriptionLabTest(testName: item.trim()));
        continue;
      }
      final map = ResponseNormalizer.asMap(item);
      if (map == null) continue;
      final testName = ResponseNormalizer.readString(
        map,
        const <String>['testName', 'name'],
      );
      if (testName == null) continue;
      final urgency = ResponseNormalizer.readString(map, const ['urgency']);
      out.add(
        PrescriptionLabTest(
          testName: testName,
          urgency: urgency == 'URGENT' ? 'URGENT' : 'ROUTINE',
          instructions:
              ResponseNormalizer.readString(map, const ['instructions']),
        ),
      );
    }
    return out;
  }

  static List<String> _readStringList(Object? raw) {
    if (raw is! List) return const <String>[];
    return raw
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static String? _extractFilename(String? pathOrUrl) {
    if (pathOrUrl == null || pathOrUrl.trim().isEmpty) return null;
    final parts = pathOrUrl.trim().split('/').where((e) => e.isNotEmpty).toList();
    return parts.isEmpty ? null : parts.last;
  }
}

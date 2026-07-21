import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hospital_management_app/models/patient.dart';
import 'package:hospital_management_app/models/doctor.dart';
import 'package:hospital_management_app/models/appointment.dart';
import 'package:hospital_management_app/models/prescription.dart';
import 'package:hospital_management_app/models/billing.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Map<String, dynamic> _convertDatesToTimestamps(Map<String, dynamic> data) {
    final Map<String, dynamic> converted = Map<String, dynamic>.from(data);
    const dateFields = [
      'dateOfBirth', 'registrationDate', 'registeredAt', 'createdAt',
      'appointmentDate', 'requestedDate', 'prescribedDate',
      'billDate', 'paymentDate', 'approvedAt',
    ];
    for (final field in dateFields) {
      if (converted.containsKey(field) && converted[field] != null) {
        final value = converted[field];
        if (value is String) {
          converted[field] = Timestamp.fromDate(DateTime.parse(value));
        } else if (value is DateTime) {
          converted[field] = Timestamp.fromDate(value);
        }
      }
    }
    return converted;
  }

  Future<String> getNextAvailableSlot(String doctorId, DateTime date) async {
    try {
      final doctorDoc = await _firestore
          .collection('doctors')
          .doc(doctorId)
          .get();

      String startTimeStr = '';

      if (doctorDoc.exists) {
        final data = doctorDoc.data()!;
        if (data['availability'] != null) {
          final av = data['availability'] as Map<String, dynamic>;
          startTimeStr = av['startTime'] as String? ?? '';
        } else {
          startTimeStr = data['startTime'] as String? ?? '';
        }
      }

      if (startTimeStr.isEmpty) {
        final userDoc = await _firestore
            .collection('users')
            .doc(doctorId)
            .get();
        if (userDoc.exists) {
          final data = userDoc.data()!;
          if (data['availability'] != null) {
            final av = data['availability'] as Map<String, dynamic>;
            startTimeStr = av['startTime'] as String? ?? '';
          } else {
            startTimeStr = data['startTime'] as String? ?? '';
          }
        }
      }

      if (startTimeStr.isEmpty) return '';

      final dateStart = DateTime(date.year, date.month, date.day);
      final dateEnd   = DateTime(date.year, date.month, date.day, 23, 59, 59);

      final snap = await _firestore
          .collection('appointments')
          .where('doctorId', isEqualTo: doctorId)
          .where('status', whereIn: ['approved', 'scheduled', 'confirmed'])
          .where('appointmentDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(dateStart))
          .where('appointmentDate',
          isLessThanOrEqualTo: Timestamp.fromDate(dateEnd))
          .get();

      final count = snap.docs.length;

      final parts  = startTimeStr.split(':');
      final hour   = int.tryParse(parts[0]) ?? 0;
      final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;

      final totalMinutes = hour * 60 + minute + (count * 15);
      final newHour   = (totalMinutes ~/ 60) % 24;
      final newMinute = totalMinutes % 60;

      final period = newHour >= 12 ? 'PM' : 'AM';
      final h12    = newHour == 0 ? 12 : (newHour > 12 ? newHour - 12 : newHour);
      final minStr = newMinute.toString().padLeft(2, '0');

      return '$h12:$minStr $period';
    } catch (e) {
      return '';
    }
  }

  Future<int> getAppointmentSerial(String appointmentId, String doctorId, DateTime date) async {
    try {
      final dateStart = DateTime(date.year, date.month, date.day);
      final dateEnd   = DateTime(date.year, date.month, date.day, 23, 59, 59);

      final snap = await _firestore
          .collection('appointments')
          .where('doctorId', isEqualTo: doctorId)
          .where('status', whereIn: ['approved', 'scheduled', 'confirmed'])
          .where('appointmentDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(dateStart))
          .where('appointmentDate',
          isLessThanOrEqualTo: Timestamp.fromDate(dateEnd))
          .orderBy('appointmentDate')
          .orderBy('approvedAt')
          .get();

      final index = snap.docs.indexWhere((d) => d.id == appointmentId);
      return index >= 0 ? index + 1 : snap.docs.length + 1;
    } catch (_) {
      return 0;
    }
  }

  // ========================= PATIENTS =========================
  Future<void> createPatient(Patient patient) async {
    final data = _convertDatesToTimestamps(patient.toMap());
    await _firestore.collection('patients').doc(patient.id).set(data);
  }

  Future<Patient?> getPatient(String patientId) async {
    if (patientId.isEmpty) return null;
    try {
      DocumentSnapshot doc =
      await _firestore.collection('patients').doc(patientId).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Patient.fromMap(data);
      }
      DocumentSnapshot userDoc =
      await _firestore.collection('users').doc(patientId).get();
      if (userDoc.exists && userDoc.data() != null) {
        final userData = userDoc.data() as Map<String, dynamic>;
        if (userData['userType'] == 'patient') {
          userData['id'] = userDoc.id;
          final patient = Patient.fromMap(userData);
          await createPatient(patient);
          return patient;
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Stream<List<Patient>> getAllPatients() {
    return _firestore.collection('patients').snapshots().map((s) => s.docs
        .map((d) {
      try {
        final data = d.data();
        data['id'] = d.id;
        return Patient.fromMap(data);
      } catch (_) {
        return null;
      }
    })
        .whereType<Patient>()
        .toList());
  }

  Future<void> updatePatient(Patient patient) async {
    final data = _convertDatesToTimestamps(patient.toMap());
    await _firestore.collection('patients').doc(patient.id).update(data);
    final userDoc = await _firestore.collection('users').doc(patient.id).get();
    if (userDoc.exists) {
      await _firestore.collection('users').doc(patient.id).update(data);
    }
  }

  // ========================= DOCTORS =========================
  Future<void> createDoctor(Doctor doctor) async {
    final data = _convertDatesToTimestamps(doctor.toMap());
    await _firestore.collection('doctors').doc(doctor.id).set(data);
  }

  Future<Doctor?> getDoctor(String doctorId) async {
    if (doctorId.isEmpty) return null;
    try {
      DocumentSnapshot doc =
      await _firestore.collection('doctors').doc(doctorId).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Doctor.fromMap(_fixDoctorData(data));
      }
      DocumentSnapshot userDoc =
      await _firestore.collection('users').doc(doctorId).get();
      if (userDoc.exists && userDoc.data() != null) {
        final userData = userDoc.data() as Map<String, dynamic>;
        if (userData['userType'] == 'doctor') {
          userData['id'] = userDoc.id;
          final doctor = Doctor.fromMap(_fixDoctorData(userData));
          await _migrateDoctorData(doctor);
          return doctor;
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Map<String, dynamic> _fixDoctorData(Map<String, dynamic> data) {
    Map<String, dynamic>? availability;
    if (data['availability'] is Map) {
      availability = Map<String, dynamic>.from(data['availability'] as Map);
    } else if (data['visitingHours'] is Map) {
      availability = Map<String, dynamic>.from(data['visitingHours'] as Map);
    }

    final rawDays = availability?['days'] ?? data['availableDays'];
    final rawStart = availability?['startTime'] ?? data['startTime'];
    final rawEnd = availability?['endTime'] ?? data['endTime'];


    print('RAW FIRESTORE DATA: $data');
    print('AVAILABILITY MAP: $availability');
    print('RAW DAYS: $rawDays');

    return {
      'id': data['id'] ?? data['uid'] ?? '',
      'uid': data['uid'] ?? data['id'] ?? '',
      'email': data['email'] ?? '',
      'firstName': data['firstName'] ?? '',
      'lastName': data['lastName'] ?? '',
      'phone': data['phone'] ?? '',
      'specialization': data['specialization'] ?? 'General Practice',
      'licenseNumber': data['licenseNumber'] ?? '',
      'qualification': data['qualification'] ?? '',
      'experienceYears': data['experienceYears'] ?? data['experience'] ?? 0,
      'consultationFee': data['consultationFee'] ?? 0.0,
      'availableDays': rawDays ??
          ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
      'startTime': rawStart ?? '09:00',
      'endTime': rawEnd ?? '17:00',
      'status': data['status'] ?? 'available',
      'userType': 'doctor',
      'dailyLimit': data['dailyLimit'] ?? 20,
    };
  }

  Future<Doctor?> getDoctorById(String doctorId) => getDoctor(doctorId);

  Future<void> _migrateDoctorData(Doctor doctor) async {
    try {
      final d = await _firestore.collection('doctors').doc(doctor.id).get();
      if (!d.exists) await createDoctor(doctor);
    } catch (_) {}
  }

  Stream<List<Doctor>> getAllDoctors() {
    return _firestore
        .collection('users')
        .where('userType', isEqualTo: 'doctor')
        .snapshots()
        .map((s) => s.docs
        .map((d) {
      try {
        final data = d.data();
        data['id'] = d.id;
        return Doctor.fromMap(_fixDoctorData(data));
      } catch (_) {
        return null;
      }
    })
        .whereType<Doctor>()
        .toList());
  }

  Stream<List<Doctor>> getDoctorsBySpecialization(String specialization) {
    return _firestore
        .collection('users')
        .where('userType', isEqualTo: 'doctor')
        .where('specialization', isEqualTo: specialization)
        .snapshots()
        .map((s) => s.docs
        .map((d) {
      try {
        final data = d.data();
        data['id'] = d.id;
        return Doctor.fromMap(_fixDoctorData(data));
      } catch (_) {
        return null;
      }
    })
        .whereType<Doctor>()
        .toList());
  }

  Future<void> updateDoctorStatus(String doctorId, String status) async {
    await _firestore
        .collection('doctors')
        .doc(doctorId)
        .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
    final userDoc = await _firestore.collection('users').doc(doctorId).get();
    if (userDoc.exists) {
      await _firestore
          .collection('users')
          .doc(doctorId)
          .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
    }
  }

  Future<void> setDoctorDailyLimit(String doctorId, int limit) async {
    final update = {'dailyLimit': limit, 'updatedAt': FieldValue.serverTimestamp()};
    await _firestore.collection('users').doc(doctorId).update(update);
    final d = await _firestore.collection('doctors').doc(doctorId).get();
    if (d.exists) await _firestore.collection('doctors').doc(doctorId).update(update);
  }

  Future<int> getDoctorDailyLimit(String doctorId) async {
    try {
      final doc = await _firestore.collection('users').doc(doctorId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return (data['dailyLimit'] as int?) ?? 20;
      }
      return 20;
    } catch (_) {
      return 20;
    }
  }

  Future<int> getDoctorAppointmentCountForDate(
      String doctorId, DateTime date) async {
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day, 23, 59, 59);
    final snap = await _firestore
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('appointmentDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('appointmentDate', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .where('status', whereIn: ['pending', 'approved', 'scheduled', 'confirmed'])
        .get();
    return snap.docs.length;
  }

  // ========================= APPOINTMENTS =========================
  Future<void> createAppointment(Appointment appointment) async {
    if (appointment.doctorId.isEmpty) {
      throw Exception('Doctor ID is required');
    }
    if (appointment.patientId.isEmpty) {
      throw Exception('Patient ID is required');
    }
    final data = _convertDatesToTimestamps(appointment.toMap());
    await _firestore.collection('appointments').doc(appointment.id).set(data);
  }

  Future<void> approveAppointment({
    required String appointmentId,
    required DateTime approvedDate,
    required String approvedTimeSlot,
    required String adminUid,
    String? adminNotes,
  }) async {
    await _firestore.collection('appointments').doc(appointmentId).update({
      'status': 'approved',
      'appointmentDate': Timestamp.fromDate(approvedDate),
      'timeSlot': approvedTimeSlot,
      'adminNotes': adminNotes,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvedBy': adminUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelAppointment({
    required String appointmentId,
    required String cancelledBy,
    String? reason,
  }) async {
    await _firestore.collection('appointments').doc(appointmentId).update({
      'status': 'cancelled',
      'adminNotes': reason,
      'cancelledBy': cancelledBy,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markNeedsReschedule(String appointmentId) async {
    await _firestore.collection('appointments').doc(appointmentId).update({
      'status': 'rescheduled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateAppointmentStatus(
      String appointmentId, String status) async {
    await _firestore.collection('appointments').doc(appointmentId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Appointment>> getPendingAppointments() {
    return _firestore
        .collection('appointments')
        .where('status', isEqualTo: 'pending')
        .orderBy('requestedDate')
        .snapshots()
        .map(_mapAppointments);
  }

  Stream<List<Appointment>> getAllAppointments({String? doctorId}) {
    Query query = _firestore
        .collection('appointments')
        .orderBy('appointmentDate', descending: true);
    if (doctorId != null && doctorId.isNotEmpty) {
      query = query.where('doctorId', isEqualTo: doctorId);
    }
    return query.snapshots().map(_mapAppointments);
  }

  Stream<List<Appointment>> getDoctorAppointmentsForDate(
      String doctorId, DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day, 23, 59, 59);
    return _firestore
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('appointmentDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('appointmentDate', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .orderBy('appointmentDate')
        .snapshots()
        .map(_mapAppointments);
  }

  Stream<Map<String, int>> getDoctorAppointmentCountsToday() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return _firestore
        .collection('appointments')
        .where('appointmentDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('appointmentDate', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .where('status', whereIn: ['approved', 'scheduled', 'confirmed'])
        .snapshots()
        .map((snap) {
      final Map<String, int> counts = {};
      for (final doc in snap.docs) {
        final data = doc.data();
        final doctorId = data['doctorId'] as String? ?? '';
        if (doctorId.isNotEmpty) {
          counts[doctorId] = (counts[doctorId] ?? 0) + 1;
        }
      }
      return counts;
    });
  }

  List<Appointment> _mapAppointments(QuerySnapshot snap) => snap.docs
      .map((d) {
    try {
      final data = d.data() as Map<String, dynamic>;
      data['id'] = d.id;
      return Appointment.fromMap(data);
    } catch (_) {
      return null;
    }
  })
      .whereType<Appointment>()
      .toList();

  Stream<List<Appointment>> getPatientAppointments(String patientId) {
    if (patientId.isEmpty) return Stream.value([]);
    return _firestore
        .collection('appointments')
        .where('patientId', isEqualTo: patientId)
        .orderBy('appointmentDate', descending: true)
        .snapshots()
        .map(_mapAppointments);
  }

  Stream<List<Appointment>> getDoctorAppointments(String doctorId) {
    if (doctorId.isEmpty) return Stream.value([]);
    return _firestore
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('appointmentDate')
        .snapshots()
        .map(_mapAppointments);
  }

  Stream<List<Appointment>> getTodayAppointments(String doctorId) {
    if (doctorId.isEmpty) return Stream.value([]);
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return _firestore
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('appointmentDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('appointmentDate', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .where('status', whereIn: ['approved', 'scheduled', 'confirmed'])
        .orderBy('appointmentDate')
        .snapshots()
        .map(_mapAppointments);
  }

  Future<List<String>> getAvailableTimeSlots(
      String doctorId, DateTime date) async {
    if (doctorId.isEmpty) return [];
    final doctor = await getDoctor(doctorId);
    if (doctor == null) return [];

    final limit = await getDoctorDailyLimit(doctorId);
    final currentCount = await getDoctorAppointmentCountForDate(doctorId, date);
    if (currentCount >= limit) return [];

    final allSlots = _generateTimeSlots(doctor.startTime, doctor.endTime);
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day, 23, 59, 59);

    final snap = await _firestore
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('appointmentDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('appointmentDate', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .where('status',
        whereIn: ['pending', 'approved', 'scheduled', 'confirmed']).get();

    final bookedSlots = snap.docs.map((d) => d.get('timeSlot') as String).toList();
    return allSlots.where((s) => !bookedSlots.contains(s)).toList();
  }

  List<String> _generateTimeSlots(String startTime, String endTime) {
    final slots = <String>[];
    int startHour = int.parse(startTime.split(':')[0]);
    int endHour = int.parse(endTime.split(':')[0]);
    for (int h = startHour; h < endHour; h++) {
      slots.add('${h.toString().padLeft(2, '0')}:00');
      slots.add('${h.toString().padLeft(2, '0')}:30');
    }
    return slots;
  }

  // ========================= PRESCRIPTIONS =========================
  Future<void> createPrescription(Prescription prescription) async {
    final data = _convertDatesToTimestamps(prescription.toMap());
    await _firestore
        .collection('prescriptions')
        .doc(prescription.id)
        .set(data);
    await _firestore
        .collection('appointments')
        .doc(prescription.appointmentId)
        .update({
      'prescriptionId': prescription.id,
      'status': 'completed',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Prescription?> getPrescription(String prescriptionId) async {
    try {
      final doc = await _firestore
          .collection('prescriptions')
          .doc(prescriptionId)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Prescription.fromMap(data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Stream<List<Prescription>> getPatientPrescriptions(String patientId) {
    return _firestore
        .collection('prescriptions')
        .where('patientId', isEqualTo: patientId)
        .orderBy('prescribedDate', descending: true)
        .snapshots()
        .map((s) => s.docs
        .map((d) {
      try {
        final data = d.data();
        data['id'] = d.id;
        return Prescription.fromMap(data);
      } catch (_) {
        return null;
      }
    })
        .whereType<Prescription>()
        .toList());
  }

  // ========================= BILLING =========================
  Future<void> createBill(Billing bill) async {
    final data = _convertDatesToTimestamps(bill.toMap());
    await _firestore.collection('bills').doc(bill.id).set(data);
  }

  Future<Billing?> getBill(String billId) async {
    try {
      final doc = await _firestore.collection('bills').doc(billId).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Billing.fromMap(data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Stream<List<Billing>> getPatientBills(String patientId) {
    return _firestore
        .collection('bills')
        .where('patientId', isEqualTo: patientId)
        .orderBy('billDate', descending: true)
        .snapshots()
        .map((s) => s.docs
        .map((d) {
      try {
        final data = d.data();
        data['id'] = d.id;
        return Billing.fromMap(data);
      } catch (_) {
        return null;
      }
    })
        .whereType<Billing>()
        .toList());
  }

  Future<void> updateBillPayment(
      String billId, String paymentStatus, String paymentMethod) async {
    await _firestore.collection('bills').doc(billId).update({
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'paymentDate': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ========================= STATISTICS =========================
  Future<Map<String, dynamic>> getDashboardStats() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    try {
      final results = await Future.wait([
        _firestore.collection('patients').get(),
        _firestore.collection('users').where('userType', isEqualTo: 'doctor').get(),
        _firestore
            .collection('appointments')
            .where('appointmentDate',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start))
            .where('appointmentDate',
            isLessThanOrEqualTo: Timestamp.fromDate(end))
            .get(),
        _firestore
            .collection('bills')
            .where('paymentStatus', isEqualTo: 'pending')
            .get(),
        _firestore
            .collection('appointments')
            .where('status', isEqualTo: 'pending')
            .get(),
      ]);
      return {
        'totalPatients': results[0].docs.length,
        'totalDoctors': results[1].docs.length,
        'todayAppointments': results[2].docs.length,
        'pendingBills': results[3].docs.length,
        'pendingAppointments': results[4].docs.length,
      };
    } catch (_) {
      return {
        'totalPatients': 0,
        'totalDoctors': 0,
        'todayAppointments': 0,
        'pendingBills': 0,
        'pendingAppointments': 0,
      };
    }
  }
}
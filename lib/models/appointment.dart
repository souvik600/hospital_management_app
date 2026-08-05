import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hospital_management_app/models/doctor.dart';

class Appointment {
  final String id;
  final String patientId;
  final String doctorId;
  final DateTime appointmentDate;
  final DateTime requestedDate;
  final String timeSlot;
  final String requestedTimeSlot;
  final String reason;
  final String status;
  final String? notes;
  final String? prescriptionId;
  final String patientName;
  final String doctorName;
  final String? adminNotes;
  final DateTime? approvedAt;
  final String? approvedBy;

  Appointment({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.appointmentDate,
    DateTime? requestedDate,
    required this.timeSlot,
    String? requestedTimeSlot,
    required this.reason,
    required this.status,
    this.notes,
    this.prescriptionId,
    this.patientName = '',
    this.doctorName = '',
    this.adminNotes,
    this.approvedAt,
    this.approvedBy,
  })  : requestedDate = requestedDate ?? appointmentDate,
        requestedTimeSlot = requestedTimeSlot ?? timeSlot;

  factory Appointment.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return Appointment(
      id: map['id'] as String? ?? '',
      patientId: map['patientId'] as String? ?? '',
      doctorId: map['doctorId'] as String? ?? '',
      appointmentDate: parseDate(map['appointmentDate']),
      requestedDate: parseDate(map['requestedDate'] ?? map['appointmentDate']),
      timeSlot: map['timeSlot'] as String? ?? '',
      requestedTimeSlot: map['requestedTimeSlot'] as String? ?? map['timeSlot'] as String? ?? '',
      reason: map['reason'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      notes: map['notes'] as String?,
      prescriptionId: map['prescriptionId'] as String?,
      patientName: map['patientName'] as String? ?? '',
      doctorName: map['doctorName'] as String? ?? '',
      adminNotes: map['adminNotes'] as String?,
      approvedAt: map['approvedAt'] != null ? parseDate(map['approvedAt']) : null,
      approvedBy: map['approvedBy'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'patientId': patientId,
    'doctorId': doctorId,
    'appointmentDate': Timestamp.fromDate(appointmentDate),
    'requestedDate': Timestamp.fromDate(requestedDate),
    'timeSlot': timeSlot,
    'requestedTimeSlot': requestedTimeSlot,
    'reason': reason,
    'status': status,
    'notes': notes,
    'prescriptionId': prescriptionId,
    'patientName': patientName,
    'doctorName': doctorName,
    'adminNotes': adminNotes,
    'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
    'approvedBy': approvedBy,
  };

  Appointment copyWith({
    String? status,
    DateTime? appointmentDate,
    String? timeSlot,
    String? adminNotes,
    DateTime? approvedAt,
    String? approvedBy,
    String? prescriptionId,
    String? notes,
  }) =>
      Appointment(
        id: id,
        patientId: patientId,
        doctorId: doctorId,
        appointmentDate: appointmentDate ?? this.appointmentDate,
        requestedDate: requestedDate,
        timeSlot: timeSlot ?? this.timeSlot,
        requestedTimeSlot: requestedTimeSlot,
        reason: reason,
        status: status ?? this.status,
        notes: notes ?? this.notes,
        prescriptionId: prescriptionId ?? this.prescriptionId,
        patientName: patientName,
        doctorName: doctorName,
        adminNotes: adminNotes ?? this.adminNotes,
        approvedAt: approvedAt ?? this.approvedAt,
        approvedBy: approvedBy ?? this.approvedBy,
      );

  // ==================== PRESCRIPTION PERMISSION METHODS ====================

  /// প্রেসক্রিপশন দেওয়ার জন্য সব শর্ত চেক করুন
  bool canPrescribe(Doctor doctor) {
    final now = DateTime.now();

    // আজকের Date
    final today = DateTime(now.year, now.month, now.day);

    // Appointment Date - this.appointmentDate ব্যবহার করুন (class field)
    final apptDate = DateTime(
      this.appointmentDate.year,
      this.appointmentDate.month,
      this.appointmentDate.day,
    );

    // ১. আজকের অ্যাপয়েন্টমেন্ট কিনা চেক করুন
    if (apptDate != today) {
      return false;
    }

    // २. Appointment Status চেক করুন
    if (!['scheduled', 'approved', 'confirmed'].contains(status)) {
      return false;
    }

    // ३. Doctor এর Working Hours চেক করুন
    try {
      final startParts = doctor.startTime.split(':');
      final endParts = doctor.endTime.split(':');

      final startTime = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
      );

      final endTime = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
      );

      // বর্তমান সময় Working Hours এর মধ্যে আছে কিনা
      return !now.isBefore(startTime) && !now.isAfter(endTime);
    } catch (e) {
      return false;
    }
  }

  /// কেন প্রেসক্রিপশন দেওয়া যাচ্ছে না তার কারণ
  String getPrescriptionBlockReason(Doctor doctor) {
    final now = DateTime.now();

    // আজকের Date
    final today = DateTime(now.year, now.month, now.day);
    final apptDate = DateTime(
      this.appointmentDate.year,
      this.appointmentDate.month,
      this.appointmentDate.day,
    );

    // ১. Date চেক
    if (apptDate != today) {
      if (apptDate.isBefore(today)) {
        return 'Cannot prescribe for past appointments';
      } else {
        final dateStr = apptDate.toString().split(' ')[0];
        return 'Can only prescribe on appointment date ($dateStr)';
      }
    }

    // २. Status চেক
    if (!['scheduled', 'approved', 'confirmed'].contains(status)) {
      return 'Appointment status is $status. Valid statuses: scheduled, approved, confirmed';
    }

    // ३. Working Hours চেক
    try {
      final startParts = doctor.startTime.split(':');
      final endParts = doctor.endTime.split(':');

      final startTime = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
      );

      final endTime = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
      );

      if (now.isBefore(startTime)) {
        return 'Not yet working hours. Start time: ${doctor.startTime}';
      }
      if (now.isAfter(endTime)) {
        return 'Working hours ended. End time: ${doctor.endTime}';
      }
    } catch (e) {
      return 'Error checking working hours: $e';
    }

    return 'Cannot prescribe at this time';
  }

  // ==================== STATUS HELPERS ====================

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved' || status == 'scheduled' || status == 'confirmed';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isPast => appointmentDate.isBefore(DateTime.now()) && !isCompleted && !isCancelled;
}
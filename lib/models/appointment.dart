
import 'package:cloud_firestore/cloud_firestore.dart';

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
      requestedTimeSlot:
      map['requestedTimeSlot'] as String? ?? map['timeSlot'] as String? ?? '',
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

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved' || status == 'scheduled' || status == 'confirmed';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isPast => appointmentDate.isBefore(DateTime.now()) && !isCompleted && !isCancelled;
}
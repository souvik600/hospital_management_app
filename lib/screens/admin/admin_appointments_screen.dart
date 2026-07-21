import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hospital_management_app/models/appointment.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:intl/intl.dart';

// ── colour palette (same as AdminDashboard) ──────────────────────
const _primaryBlue = Color(0xFF1A3C6E);
const _accentBlue  = Color(0xFF2E82E8);
const _bgGray      = Color(0xFFF0F4F9);
const _textDark    = Color(0xFF1A1F2E);
const _textMid     = Color(0xFF6B7280);
const _success     = Color(0xFF10B981);
const _warning     = Color(0xFFF59E0B);
const _danger      = Color(0xFFEF4444);
const _teal        = Color(0xFF06B6D4);

class AdminAppointmentsScreen extends StatefulWidget {
  final String adminUid;
  const AdminAppointmentsScreen({super.key, required this.adminUid});

  @override
  State<AdminAppointmentsScreen> createState() =>
      _AdminAppointmentsScreenState();
}

class _AdminAppointmentsScreenState extends State<AdminAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  final _db = DatabaseService();
  final _firestore = FirebaseFirestore.instance;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGray,
      appBar: AppBar(
        backgroundColor: _primaryBlue,
        foregroundColor: Colors.white,
        title: const Text('Appointments',
            style: TextStyle(fontWeight: FontWeight.bold)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_primaryBlue, Color(0xFF2563EB)],
            ),
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Completed'),
            Tab(text: 'Doctor Overview'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _PendingTab(db: _db, adminUid: widget.adminUid),
          _ApprovedTab(db: _db, adminUid: widget.adminUid),
          _CompletedCancelledTab(db: _db),
          _DoctorOverviewTab(db: _db, firestore: _firestore),
        ],
      ),
    );
  }
}

// ================================================================
// TAB 1 — PENDING  (admin must approve + set date/time)
// ================================================================
class _PendingTab extends StatelessWidget {
  final DatabaseService db;
  final String adminUid;
  const _PendingTab({required this.db, required this.adminUid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Appointment>>(
      stream: db.getPendingAppointments(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return _emptyState('No pending appointments', Icons.hourglass_empty);
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: list.length,
          itemBuilder: (_, i) => _PendingCard(
            appointment: list[i],
            db: db,
            adminUid: adminUid,
          ),
        );
      },
    );
  }
}

class _PendingCard extends StatelessWidget {
  final Appointment appointment;
  final DatabaseService db;
  final String adminUid;
  const _PendingCard(
      {required this.appointment, required this.db, required this.adminUid});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: _warning, width: 4)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: _warning.withValues(alpha: 0.12),
                  child: Text(
                    appointment.patientName.isNotEmpty
                        ? appointment.patientName[0].toUpperCase()
                        : 'P',
                    style: const TextStyle(
                        color: _warning, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appointment.patientName.isNotEmpty
                            ? appointment.patientName
                            : 'Unknown Patient',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _textDark),
                      ),
                      Text(
                        'Dr. ${appointment.doctorName}',
                        style: const TextStyle(fontSize: 12, color: _textMid),
                      ),
                    ],
                  ),
                ),
                _statusBadge('PENDING', _warning),
              ],
            ),
            const SizedBox(height: 10),
            // ★ FIX: requestedDate দেখাচ্ছি, appointmentDate নয়
            _infoRow(Icons.event_rounded,
                'Requested: ${DateFormat('MMM d, y').format(appointment.requestedDate)}'),
            _infoRow(Icons.access_time_rounded,
                'Preferred time: ${appointment.requestedTimeSlot.isNotEmpty ? appointment.requestedTimeSlot : "Any"}'),
            _infoRow(Icons.medical_services_outlined,
                'Reason: ${appointment.reason}'),
            const SizedBox(height: 12),
            // Action buttons
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _showApproveDialog(context, appointment, db, adminUid),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Approve & Set Time'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _showCancelDialog(context, appointment, db, 'admin'),
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _danger,
                      side: const BorderSide(color: _danger),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Approve Dialog ───────────────────────────────────────────────
void _showApproveDialog(BuildContext context, Appointment appointment,
    DatabaseService db, String adminUid) {
  // ★ FIX: requestedDate থেকে initial date নাও
  DateTime selectedDate = appointment.requestedDate;
  String? autoSlot;
  bool loadingSlot = false;
  final notesCtrl = TextEditingController();

  showDialog(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setS) {
        Future<void> loadSlot() async {
          setS(() => loadingSlot = true);
          final slot = await db.getNextAvailableSlot(
              appointment.doctorId, selectedDate);
          setS(() {
            autoSlot    = slot;
            loadingSlot = false;
          });
        }

        if (autoSlot == null && !loadingSlot) {
          loadSlot();
        }

        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.all(16),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Header ──────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        colors: [_primaryBlue, Color(0xFF2563EB)]),
                    borderRadius:
                    BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.event_available_rounded,
                          color: Colors.white),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text('Approve Appointment',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Patient info ────────────────────────
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _bgGray,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              _dialogInfoRow('Patient',
                                  appointment.patientName.isNotEmpty
                                      ? appointment.patientName
                                      : 'Unknown'),
                              _dialogInfoRow(
                                  'Doctor', 'Dr. ${appointment.doctorName}'),
                              _dialogInfoRow('Reason', appointment.reason),
                              // ★ FIX: requestedDate দেখাচ্ছি
                              _dialogInfoRow(
                                  'Requested',
                                  DateFormat('MMM d, y')
                                      .format(appointment.requestedDate)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ── Date picker ─────────────────────────
                        const Text('Set Appointment Date',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: _textDark)),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now()
                                  .add(const Duration(days: 90)),
                            );
                            if (picked != null) {
                              setS(() {
                                selectedDate = picked;
                                autoSlot     = null;
                              });
                              await loadSlot();
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: _bgGray,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: _accentBlue.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded,
                                    color: _accentBlue, size: 18),
                                const SizedBox(width: 10),
                                Text(
                                  DateFormat('EEEE, MMMM d, y')
                                      .format(selectedDate),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: _textDark),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ── Auto assigned slot ──────────────────
                        const Text('Assigned Time Slot',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: _textDark)),
                        const SizedBox(height: 8),
                        if (loadingSlot)
                          const Center(child: CircularProgressIndicator())
                        else if (autoSlot == null || autoSlot!.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _danger.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.warning_rounded,
                                    color: _danger, size: 18),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Could not calculate time slot. Check doctor visiting hours.',
                                    style: TextStyle(
                                        color: _danger, fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: _success.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: _success.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.access_time_rounded,
                                    color: _success, size: 20),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      autoSlot!,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: _success,
                                      ),
                                    ),
                                    const Text(
                                      'Auto-assigned based on serial',
                                      style: TextStyle(
                                          fontSize: 11, color: _textMid),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),

                        // ── Admin notes ─────────────────────────
                        TextFormField(
                          controller: notesCtrl,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Notes to patient (optional)',
                            filled: true,
                            fillColor: _bgGray,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Bottom buttons ───────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                              padding:
                              const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10))),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: (autoSlot == null || autoSlot!.isEmpty)
                              ? null
                              : () async {
                            Navigator.pop(context);
                            await db.approveAppointment(
                              appointmentId: appointment.id,
                              approvedDate: selectedDate,
                              approvedTimeSlot: autoSlot!,
                              adminUid: adminUid,
                              adminNotes:
                              notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      '✅ Appointment approved!'),
                                  backgroundColor: _success,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Confirm Approval'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _success,
                            foregroundColor: Colors.white,
                            padding:
                            const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

// ── Cancel / Reject Dialog ────────────────────────────────────────
void _showCancelDialog(BuildContext context, Appointment appointment,
    DatabaseService db, String cancelledBy) {
  final reasonCtrl = TextEditingController();
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: const [
          Icon(Icons.cancel_outlined, color: _danger),
          SizedBox(width: 8),
          Text('Cancel Appointment', style: TextStyle(fontSize: 16)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Are you sure you want to cancel this appointment?'),
          const SizedBox(height: 12),
          TextFormField(
            controller: reasonCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Reason (optional)',
              filled: true,
              fillColor: _bgGray,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('No'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            await db.cancelAppointment(
              appointmentId: appointment.id,
              cancelledBy: cancelledBy,
              reason: reasonCtrl.text.trim().isEmpty
                  ? null
                  : reasonCtrl.text.trim(),
            );
          },
          style: ElevatedButton.styleFrom(
              backgroundColor: _danger, foregroundColor: Colors.white),
          child: const Text('Yes, Cancel'),
        ),
      ],
    ),
  );
}

// ================================================================
// TAB 2 — APPROVED (admin can still cancel; shows assigned time)
// ================================================================
class _ApprovedTab extends StatelessWidget {
  final DatabaseService db;
  final String adminUid;
  const _ApprovedTab({required this.db, required this.adminUid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Appointment>>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('status', whereIn: ['approved', 'scheduled', 'confirmed'])
          .orderBy('appointmentDate')
          .snapshots()
          .map((s) => s.docs
          .map((d) {
        try {
          final data = d.data();
          data['id'] = d.id;
          return Appointment.fromMap(data);
        } catch (_) {
          return null;
        }
      })
          .whereType<Appointment>()
          .toList()),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return _emptyState('No approved appointments', Icons.event_available);
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: list.length,
          itemBuilder: (_, i) => _ApprovedCard(
            appointment: list[i],
            db: db,
          ),
        );
      },
    );
  }
}

class _ApprovedCard extends StatelessWidget {
  final Appointment appointment;
  final DatabaseService db;
  const _ApprovedCard({required this.appointment, required this.db});

  @override
  Widget build(BuildContext context) {
    final isPast = appointment.appointmentDate.isBefore(DateTime.now());
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:
        Border(left: BorderSide(color: isPast ? _danger : _success, width: 4)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ───────────────────────────────────────
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _success.withValues(alpha: 0.12),
                  child: Text(
                    appointment.patientName.isNotEmpty
                        ? appointment.patientName[0].toUpperCase()
                        : 'P',
                    style: const TextStyle(
                        color: _success, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appointment.patientName.isNotEmpty
                            ? appointment.patientName
                            : 'Unknown Patient',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _textDark),
                      ),
                      Text('Dr. ${appointment.doctorName}',
                          style: const TextStyle(fontSize: 12, color: _textMid)),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'cancel') {
                      _showCancelDialog(context, appointment, db, 'admin');
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'cancel',
                      child: Row(children: [
                        Icon(Icons.cancel_outlined, color: _danger, size: 18),
                        SizedBox(width: 8),
                        Text('Cancel', style: TextStyle(color: _danger)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // ── Date & Time ──────────────────────────────────────
            _infoRow(
              Icons.calendar_today_rounded,
              // ★ FIX: appointmentDate (admin এর set করা date)
              'Date: ${DateFormat('EEE, MMM d, y').format(appointment.appointmentDate)}',
            ),
            _infoRow(Icons.access_time_rounded,
                'Time: ${appointment.timeSlot.isNotEmpty ? appointment.timeSlot : "—"}'),

            const SizedBox(height: 8),

            // ── Serial badge ─────────────────────────────────────
            FutureBuilder<int>(
              future: db.getAppointmentSerial(
                appointment.id,
                appointment.doctorId,
                appointment.appointmentDate,
              ),
              builder: (ctx, snap) {
                if (!snap.hasData) return const SizedBox.shrink();
                return Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _accentBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: _accentBlue.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.format_list_numbered_rounded,
                              size: 14, color: _accentBlue),
                          const SizedBox(width: 5),
                          Text(
                            'Serial #${snap.data}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _accentBlue),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isPast) ...[
                      const Icon(Icons.warning_amber_rounded,
                          size: 14, color: _danger),
                      const SizedBox(width: 4),
                      const Text('Past',
                          style: TextStyle(
                              fontSize: 11,
                              color: _danger,
                              fontWeight: FontWeight.bold)),
                    ] else
                      _statusBadge(appointment.status.toUpperCase(), _success),
                  ],
                );
              },
            ),

            // ── Admin notes ──────────────────────────────────────
            if (appointment.adminNotes != null &&
                appointment.adminNotes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _infoRow(Icons.note_rounded, 'Note: ${appointment.adminNotes}'),
            ],
          ],
        ),
      ),
    );
  }
}

// ================================================================
// TAB 3 — COMPLETED / CANCELLED
// ================================================================
class _CompletedCancelledTab extends StatelessWidget {
  final DatabaseService db;
  const _CompletedCancelledTab({required this.db});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Appointment>>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('status', whereIn: ['completed', 'cancelled', 'rescheduled'])
          .orderBy('appointmentDate', descending: true)
          .snapshots()
          .map((s) => s.docs
          .map((d) {
        try {
          final data = d.data();
          data['id'] = d.id;
          return Appointment.fromMap(data);
        } catch (_) {
          return null;
        }
      })
          .whereType<Appointment>()
          .toList()),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return _emptyState('No past appointments', Icons.history);
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final apt = list[i];
            final color = apt.status == 'completed'
                ? _success
                : apt.status == 'cancelled'
                ? _danger
                : _warning;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border(left: BorderSide(color: color, width: 3)),
              ),
              child: ListTile(
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                title: Text(
                  apt.patientName.isNotEmpty ? apt.patientName : 'Unknown',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                ),
                subtitle: Text(
                  'Dr. ${apt.doctorName}  •  ${DateFormat('MMM d, y').format(apt.appointmentDate)}',
                  style: const TextStyle(fontSize: 11, color: _textMid),
                ),
                trailing: _statusBadge(apt.status.toUpperCase(), color),
              ),
            );
          },
        );
      },
    );
  }
}

// ================================================================
// TAB 4 — DOCTOR OVERVIEW  (today's counts + daily limit setting)
// ================================================================
class _DoctorOverviewTab extends StatelessWidget {
  final DatabaseService db;
  final FirebaseFirestore firestore;
  const _DoctorOverviewTab({required this.db, required this.firestore});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: firestore
          .collection('users')
          .where('userType', isEqualTo: 'doctor')
          .snapshots(),
      builder: (context, doctorSnap) {
        if (!doctorSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return StreamBuilder<Map<String, int>>(
          stream: db.getDoctorAppointmentCountsToday(),
          builder: (context, countSnap) {
            final counts = countSnap.data ?? {};
            final doctors = doctorSnap.data!.docs;

            if (doctors.isEmpty) {
              return _emptyState('No doctors found', Icons.medical_services_outlined);
            }

            return ListView(
              padding: const EdgeInsets.all(14),
              children: [
                // Summary header
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [_primaryBlue, Color(0xFF2563EB)]),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.today_rounded,
                          color: Colors.white, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Today's Overview",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15)),
                            Text(
                              DateFormat('EEEE, MMMM d').format(DateTime.now()),
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${counts.values.fold(0, (a, b) => a + b)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 28),
                          ),
                          const Text('Total Appointments',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
                ...doctors.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final doctorId = doc.id;
                  final firstName = data['firstName'] as String? ?? '';
                  final lastName = data['lastName'] as String? ?? '';
                  final name = '$firstName $lastName'.trim().isEmpty
                      ? (data['name'] as String? ?? 'Unknown Doctor')
                      : '$firstName $lastName'.trim();
                  final spec = data['specialization'] as String? ?? 'General';
                  final limit = (data['dailyLimit'] as int?) ?? 20;
                  final count = counts[doctorId] ?? 0;
                  final percentage = limit > 0 ? count / limit : 0.0;
                  final barColor = percentage >= 0.9
                      ? _danger
                      : percentage >= 0.6
                      ? _warning
                      : _success;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2))
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor:
                              _accentBlue.withValues(alpha: 0.12),
                              child: Text(
                                name.isNotEmpty
                                    ? name[0].toUpperCase()
                                    : 'D',
                                style: const TextStyle(
                                    color: _accentBlue,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Dr. $name',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: _textDark)),
                                  Text(spec,
                                      style: const TextStyle(
                                          fontSize: 12, color: _textMid)),
                                ],
                              ),
                            ),
                            // Edit limit button
                            IconButton(
                              icon: const Icon(Icons.edit_rounded,
                                  size: 18, color: _textMid),
                              onPressed: () => _showSetLimitDialog(
                                  context, doctorId, name, limit, db),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Appointments Today',
                                style: TextStyle(
                                    fontSize: 12, color: _textMid)),
                            Text('$count / $limit',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: barColor)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: percentage.clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade100,
                            valueColor:
                            AlwaysStoppedAnimation<Color>(barColor),
                          ),
                        ),
                        if (percentage >= 1.0) ...[
                          const SizedBox(height: 6),
                          const Row(
                            children: [
                              Icon(Icons.block_rounded,
                                  color: _danger, size: 14),
                              SizedBox(width: 4),
                              Text('Daily limit reached — no more bookings',
                                  style: TextStyle(
                                      color: _danger,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ],
            );
          },
        );
      },
    );
  }
}

// ── Set Daily Limit Dialog ────────────────────────────────────────
void _showSetLimitDialog(BuildContext context, String doctorId, String name,
    int currentLimit, DatabaseService db) {
  final ctrl = TextEditingController(text: currentLimit.toString());
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Set Daily Limit\nDr. $name',
          style: const TextStyle(fontSize: 15)),
      content: TextFormField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: 'Max appointments per day',
          filled: true,
          fillColor: _bgGray,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          prefixIcon: const Icon(Icons.calendar_today_rounded,
              color: _primaryBlue, size: 18),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            final limit = int.tryParse(ctrl.text);
            if (limit == null || limit < 1) return;
            Navigator.pop(context);
            await db.setDoctorDailyLimit(doctorId, limit);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Daily limit set to $limit for Dr. $name'),
                  backgroundColor: _success,
                ),
              );
            }
          },
          style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue, foregroundColor: Colors.white),
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

// ================================================================
// SHARED HELPERS
// ================================================================
Widget _statusBadge(String label, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(label,
        style: TextStyle(
            fontSize: 9, fontWeight: FontWeight.bold, color: color)),
  );
}

Widget _infoRow(IconData icon, String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Icon(icon, size: 13, color: _textMid),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: 12, color: _textMid)),
        ),
      ],
    ),
  );
}

Widget _dialogInfoRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 70,
          child: Text('$label:',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _textDark)),
        ),
        Expanded(
          child: Text(value,
              style: const TextStyle(fontSize: 12, color: _textMid)),
        ),
      ],
    ),
  );
}

Widget _emptyState(String msg, IconData icon) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: Colors.grey.shade100, shape: BoxShape.circle),
          child: Icon(icon, size: 48, color: Colors.grey.shade300),
        ),
        const SizedBox(height: 12),
        Text(msg,
            style: TextStyle(fontSize: 15, color: Colors.grey.shade500)),
      ],
    ),
  );
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hospital_management_app/models/doctor.dart';
import 'package:hospital_management_app/models/appointment.dart';
import 'package:hospital_management_app/services/auth_service.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

// ─── Color tokens ───────────────────────────────────────────────
class _C {
  static const bg        = Color(0xFFF5F7FA);
  static const card      = Color(0xFFFFFFFF);
  static const primary   = Color(0xFF2E5C8A);
  static const primaryL  = Color(0xFFE8F1F9);
  static const textDark  = Color(0xFF1A2332);
  static const textMid   = Color(0xFF6B7A8D);
  static const textLight = Color(0xFF9AA5B4);
  static const border    = Color(0xFFE5EAF0);
  static const success   = Color(0xFF4CAF50);
  static const warn      = Color(0xFFFF9800);
}

class AppointmentBooking extends StatefulWidget {
  const AppointmentBooking({super.key});

  @override
  State<AppointmentBooking> createState() => _AppointmentBookingState();
}

class _AppointmentBookingState extends State<AppointmentBooking>
    with SingleTickerProviderStateMixin {
  final DatabaseService _db = DatabaseService();
  final _formKey = GlobalKey<FormState>();

  int _step = 0;
  String? _selectedSpec;
  Doctor? _selectedDoctor;
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  CalendarFormat _calFmt = CalendarFormat.month;

  // visiting hours cache (step 2 থেকে step 3 summary তে দেখাবে)
  String _cachedVisitingHours = '';

  final _reasonCtrl = TextEditingController();
  final _notesCtrl  = TextEditingController();

  late final AnimationController _fadeCtrl;
  late final Animation<double>   _fadeAnim;

  final List<Map<String, dynamic>> _specs = [
    {'label': 'General Physician', 'icon': Icons.local_hospital_outlined},
    {'label': 'Cardiologist',      'icon': Icons.favorite_border},
    {'label': 'Dermatologist',     'icon': Icons.spa_outlined},
    {'label': 'Neurologist',       'icon': Icons.psychology_outlined},
    {'label': 'Orthopedic',        'icon': Icons.accessibility_new_outlined},
    {'label': 'Pediatrician',      'icon': Icons.child_care_outlined},
    {'label': 'Psychiatrist',      'icon': Icons.self_improvement_outlined},
    {'label': 'Surgeon',           'icon': Icons.medical_services_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _reasonCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _goStep(int s) {
    if (s < 0 || s > 3) return;
    _fadeCtrl.reset();
    setState(() => _step = s);
    _fadeCtrl.forward();
  }

  // ───────────────────── build ─────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildStepIndicator(),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: _buildCurrentStep(),
                  ),
                ),
              ],
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  // ─── AppBar ──────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _C.primary,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Book Appointment',
        style: TextStyle(
            color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _C.border),
      ),
    );
  }

  // ─── Step Indicator ──────────────────────────────────────────
  Widget _buildStepIndicator() {
    final steps = ['Specialization', 'Doctor', 'Date & Time', 'Confirm'];
    return Container(
      color: _C.card,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        children: List.generate(steps.length, (i) {
          final done   = i < _step;
          final active = i == _step;
          return Expanded(
            child: Row(
              children: [
                Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done
                            ? _C.success
                            : active
                            ? _C.primary
                            : _C.border,
                      ),
                      child: Center(
                        child: done
                            ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 14)
                            : Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: active ? Colors.white : _C.textLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      steps[i],
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        color: active ? _C.primary : _C.textLight,
                      ),
                    ),
                  ],
                ),
                if (i < steps.length - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 18),
                      color: done ? _C.success : _C.border,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ─── Current Step ────────────────────────────────────────────
  Widget _buildCurrentStep() {
    switch (_step) {
      case 0:  return _stepSpecialization();
      case 1:  return _stepDoctor();
      case 2:  return _stepDateTime();
      case 3:  return _stepConfirm();
      default: return const SizedBox();
    }
  }

  // ─── Bottom Bar ──────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      color: _C.card,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Row(
        children: [
          if (_step > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: () => _goStep(_step - 1),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _C.primary,
                  side: const BorderSide(color: _C.primary),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Back',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          if (_step > 0) const SizedBox(width: 12),
          if (_step < 3)
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _step == 2 ? 'Review' : 'Continue',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ),
          if (_step == 3)
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    _bookAppointment();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.success,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Confirm Booking',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // STEP 0 — Specialization
  // ═══════════════════════════════════════════════════════════════
  Widget _stepSpecialization() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('What type of doctor do you need?',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _C.textDark)),
          const SizedBox(height: 4),
          const Text('Select a specialization to continue',
              style: TextStyle(fontSize: 13, color: _C.textMid)),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.6,
            ),
            itemCount: _specs.length,
            itemBuilder: (_, i) {
              final spec = _specs[i]['label'] as String;
              final icon = _specs[i]['icon'] as IconData;
              final sel  = _selectedSpec == spec;
              return GestureDetector(
                onTap: () => setState(() {
                  _selectedSpec   = spec;
                  _selectedDoctor = null;
                  _cachedVisitingHours = '';
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: sel ? _C.primaryL : _C.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sel ? _C.primary : _C.border,
                      width: sel ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(icon,
                          color: sel ? _C.primary : _C.textMid, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          spec,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: sel ? _C.primary : _C.textDark,
                          ),
                        ),
                      ),
                      if (sel)
                        const Icon(Icons.check_circle_rounded,
                            color: _C.primary, size: 16),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // STEP 1 — Doctor
  // ═══════════════════════════════════════════════════════════════
  Widget _stepDoctor() {
    if (_selectedSpec == null) {
      return _emptyState(
          Icons.medical_services_outlined, 'Select a specialization first');
    }
    return StreamBuilder<List<Doctor>>(
      stream: _db.getDoctorsBySpecialization(_selectedSpec!),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: _C.primary));
        }
        if (snap.hasError) {
          return _emptyState(
              Icons.error_outline, 'Could not load doctors');
        }
        final docs = snap.data ?? [];
        if (docs.isEmpty) {
          return _emptyState(Icons.person_off_outlined,
              'No doctors available for $_selectedSpec');
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _doctorCard(docs[i]),
        );
      },
    );
  }

  Widget _doctorCard(Doctor doc) {
    final sel = _selectedDoctor?.id == doc.id;
    return GestureDetector(
      onTap: () => setState(() {
        _selectedDoctor      = doc;
        _cachedVisitingHours = '';
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: sel ? _C.primary : _C.border,
            width: sel ? 1.5 : 1,
          ),
          boxShadow: sel
              ? [
            BoxShadow(
                color: _C.primary.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: sel ? _C.primaryL : const Color(0xFFF0F4F8),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  doc.fullName.isNotEmpty
                      ? doc.fullName[0].toUpperCase()
                      : 'D',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: sel ? _C.primary : _C.textMid,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dr. ${doc.fullName}',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _C.textDark)),
                  const SizedBox(height: 4),
                  Text(doc.qualification,
                      style: const TextStyle(
                          fontSize: 12, color: _C.textMid)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _pill(Icons.work_outline,
                          '${doc.experienceYears} yrs', false),
                      const SizedBox(width: 8),
                      _pill(Icons.payments_outlined,
                          '৳${doc.consultationFee}', true),
                    ],
                  ),
                ],
              ),
            ),
            if (sel)
              Container(
                width: 24, height: 24,
                decoration: const BoxDecoration(
                    color: _C.primary, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 14),
              ),
          ],
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String text, bool green) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: green
            ? const Color(0xFFE8F5E9)
            : const Color(0xFFF0F4F8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: green ? _C.success : _C.textMid),
          const SizedBox(width: 3),
          Text(text,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: green ? _C.success : _C.textMid)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // STEP 2 — Date & Time (visiting hours read-only)
  // ═══════════════════════════════════════════════════════════════
  Widget _stepDateTime() {
    if (_selectedDoctor == null) {
      return _emptyState(
          Icons.calendar_today_outlined, 'Select a doctor first');
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Calendar ──────────────────────────────────────────
          const Text('Pick a date',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _C.textDark)),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: _C.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _C.border),
            ),
            child: TableCalendar(
              firstDay: DateTime.now(),
              lastDay: DateTime.now().add(const Duration(days: 30)),
              focusedDay: _focusedDay,
              calendarFormat: _calFmt,
              selectedDayPredicate: (d) => isSameDay(_selectedDate, d),
              onFormatChanged: (f) => setState(() => _calFmt = f),
              onDaySelected: (sel, foc) {
                if (!isSameDay(_selectedDate, sel)) {
                  setState(() {
                    _selectedDate = sel;
                    _focusedDay   = foc;
                  });
                }
              },
              onPageChanged: (foc) => _focusedDay = foc,
              enabledDayPredicate: (d) {
                print('Doctor availableDays: ${_selectedDoctor!.availableDays}');
                if (d.isBefore(
                    DateTime.now().subtract(const Duration(days: 1)))) {
                  return false;
                }
                if (_selectedDoctor!.availableDays.isEmpty) return true;
                return _selectedDoctor!.availableDays
                    .contains(DateFormat('EEEE').format(d));
              },
              calendarStyle: CalendarStyle(
                selectedDecoration: const BoxDecoration(
                    color: _C.primary, shape: BoxShape.circle),
                todayDecoration: BoxDecoration(
                    color: _C.primary.withValues(alpha: 0.25),
                    shape: BoxShape.circle),
                outsideDaysVisible: false,
                weekendTextStyle: const TextStyle(color: _C.textDark),
                defaultTextStyle: const TextStyle(color: _C.textDark),
              ),
              headerStyle: HeaderStyle(
                formatButtonVisible: true,
                titleCentered: true,
                titleTextStyle: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: _C.textDark),
                formatButtonDecoration: BoxDecoration(
                  color: _C.primaryL,
                  borderRadius: BorderRadius.circular(8),
                ),
                formatButtonTextStyle:
                const TextStyle(color: _C.primary, fontSize: 12),
                leftChevronIcon:
                const Icon(Icons.chevron_left, color: _C.textDark),
                rightChevronIcon:
                const Icon(Icons.chevron_right, color: _C.textDark),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // ── Selected date chip ─────────────────────────────────
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _C.primaryL,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.event_rounded,
                    color: _C.primary, size: 16),
                const SizedBox(width: 8),
                Text(
                  DateFormat('EEEE, MMMM d, y').format(_selectedDate),
                  style: const TextStyle(
                      color: _C.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // ── Visiting hours header ──────────────────────────────
          const Text('Visiting Hours',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _C.textDark)),
          const SizedBox(height: 4),
          const Text(
              'Please arrive within the visiting hours shown below',
              style: TextStyle(fontSize: 12, color: _C.textMid)),
          const SizedBox(height: 14),
          // ── Visiting hours card ────────────────────────────────
          _buildVisitingHoursDisplay(),
        ],
      ),
    );
  }

  Widget _buildVisitingHoursDisplay() {
    if (_selectedDoctor == null || _selectedDoctor!.id.isEmpty) {
      return _infoBox(Icons.info_outline, 'Doctor info incomplete.', _C.warn);
    }
    return FutureBuilder<Map<String, String>>(
      future: _getDoctorVisitingHours(_selectedDoctor!.id),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: _C.primary),
              ));
        }
        if (snap.hasError || snap.data == null) {
          return _infoBox(Icons.error_outline,
              'Could not load visiting hours.', _C.warn);
        }

        final hours     = snap.data!;
        final startTime = hours['startTime'] ?? '';
        final endTime   = hours['endTime']   ?? '';

        if (startTime.isEmpty || endTime.isEmpty) {
          return _infoBox(Icons.schedule_outlined,
              'Visiting hours not set for this doctor.', _C.warn);
        }

        final displayStart = _formatTo12Hour(startTime);
        final displayEnd   = _formatTo12Hour(endTime);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _cachedVisitingHours.isEmpty) {
            setState(() {
              _cachedVisitingHours = '$displayStart – $displayEnd';
            });
          }
        });

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
          decoration: BoxDecoration(
            color: _C.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _C.border),
          ),
          child: Column(
            children: [
              Container(
                width: 64, height: 64,
                decoration: const BoxDecoration(
                    color: _C.primaryL, shape: BoxShape.circle),
                child: const Icon(Icons.access_time_rounded,
                    color: _C.primary, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                '$displayStart – $displayEnd',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: _C.primary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Doctor's visiting hours",
                style: TextStyle(fontSize: 13, color: _C.textMid),
              ),
              const SizedBox(height: 20),
              const Divider(color: _C.border),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: _C.warn.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _C.warn.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.info_outline, size: 16, color: _C.warn),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'You will get your exact appointment\ntime after reviewing your request.',
                        style: TextStyle(fontSize: 12, color: _C.warn, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatTo12Hour(String time24) {
    try {
      final parts = time24.split(':');
      int hour = int.parse(parts[0]);
      final min = parts.length > 1 ? parts[1].padLeft(2, '0') : '00';
      final period = hour >= 12 ? 'PM' : 'AM';
      if (hour == 0) hour = 12;
      else if (hour > 12) hour -= 12;
      return '$hour:$min $period';
    } catch (_) {
      return time24;
    }
  }

  Future<Map<String, String>> _getDoctorVisitingHours(String doctorId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('doctors')
          .doc(doctorId)
          .get();

      if (!doc.exists) return {};
      final data = doc.data()!;

      // 1. availability nested map (actual structure)
      if (data['availability'] != null) {
        final av = data['availability'] as Map<String, dynamic>;
        return {
          'startTime': av['startTime'] as String? ?? '',
          'endTime':   av['endTime']   as String? ?? '',
        };
      }

      // 2. visitingHours nested map
      if (data['visitingHours'] != null) {
        final vh = data['visitingHours'] as Map<String, dynamic>;
        return {
          'startTime': vh['startTime'] as String? ?? '',
          'endTime':   vh['endTime']   as String? ?? '',
        };
      }

      // 3. top-level fallback
      return {
        'startTime': data['startTime'] as String? ?? '',
        'endTime':   data['endTime']   as String? ?? '',
      };

    } catch (e) {
      debugPrint('❌ Error: $e');
      return {};
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // STEP 3 — Confirm
  // ═══════════════════════════════════════════════════════════════
  Widget _stepConfirm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Summary card ────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _C.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _C.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Appointment summary',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _C.textDark)),
                  const SizedBox(height: 16),
                  _summaryRow(Icons.person_outlined, 'Doctor',
                      'Dr. ${_selectedDoctor?.fullName ?? ""}'),
                  _summaryRow(Icons.local_hospital_outlined,
                      'Specialization', _selectedSpec ?? ''),
                  _summaryRow(Icons.calendar_month_outlined, 'Date',
                      DateFormat('EEE, MMM d, y').format(_selectedDate)),
                  // ★ Time slot নয়, visiting hours দেখাও
                  _summaryRow(
                    Icons.access_time_rounded,
                    'Visiting Hours',
                    _cachedVisitingHours.isNotEmpty
                        ? _cachedVisitingHours
                        : 'See visiting hours',
                  ),
                  _summaryRow(Icons.payments_outlined, 'Fee',
                      '৳ ${_selectedDoctor?.consultationFee ?? 0}',
                      isLast: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // ── Pending note ─────────────────────────────────────
            _infoBox(
              Icons.pending_actions_outlined,
              'Your request will be reviewed by admin. '
                  'Exact time will be confirmed via notification.',
              _C.primary,
            ),
            const SizedBox(height: 20),
            // ── Reason field ─────────────────────────────────────
            const Text('Reason for visit',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _C.textDark)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _reasonCtrl,
              maxLines: 2,
              decoration: _inputDecor(
                  'Describe your symptoms briefly', Icons.notes_rounded),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter a reason'
                  : null,
            ),
            const SizedBox(height: 16),
            // ── Notes field ───────────────────────────────────────
            const Text('Additional notes (optional)',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _C.textDark)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: _inputDecor(
                  'Any extra information for the doctor',
                  Icons.description_outlined),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(IconData icon, String label, String value,
      {bool isLast = false}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: _C.primary),
              const SizedBox(width: 12),
              SizedBox(
                width: 110,
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 13,
                        color: _C.textMid,
                        fontWeight: FontWeight.w500)),
              ),
              Expanded(
                child: Text(value,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _C.textDark)),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(color: _C.border, height: 1),
      ],
    );
  }


  InputDecoration _inputDecor(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _C.textLight, fontSize: 13),
      prefixIcon: Icon(icon, color: _C.textMid, size: 20),
      filled: true,
      fillColor: _C.card,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _C.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _C.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _C.primary, width: 1.5),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════════════════════════
  Widget _emptyState(IconData icon, String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: _C.border),
          const SizedBox(height: 16),
          Text(msg,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: _C.textMid)),
        ],
      ),
    );
  }

  Widget _infoBox(IconData icon, String msg, Color c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: c, size: 18),
          const SizedBox(width: 10),
          Expanded(
              child: Text(msg,
                  style: TextStyle(
                      color: c,
                      fontSize: 13,
                      fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  // ─── Navigation validation ────────────────────────────────────
  void _onNext() {
    if (_step == 0 && _selectedSpec == null) {
      _snack('Please select a specialization');
      return;
    }
    if (_step == 1 && _selectedDoctor == null) {
      _snack('Please select a doctor');
      return;
    }
    // step 2: কোনো slot select করতে হবে না, সরাসরি next
    if (_step < 3) _goStep(_step + 1);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: _C.warn,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ─── Book appointment ─────────────────────────────────────────
  void _bookAppointment() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final userId      = authService.currentUser?.uid;

    if (userId == null) {
      _snack('User not authenticated');
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
      const Center(child: CircularProgressIndicator(color: _C.primary)),
    );

    try {
      // ★ Firestore থেকে patient এর real name আনো
      String patientName = authService.currentUser?.displayName ?? '';

      if (patientName.isEmpty) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        if (userDoc.exists) {
          final data      = userDoc.data()!;
          final firstName = data['firstName'] as String? ?? '';
          final lastName  = data['lastName']  as String? ?? '';
          patientName     = '$firstName $lastName'.trim();
          if (patientName.isEmpty) {
            patientName = data['name'] as String? ?? '';
          }
        }
      }

      final appointment = Appointment(
        id: const Uuid().v4(),
        patientId: userId,
        doctorId:  _selectedDoctor!.id,
        appointmentDate:  _selectedDate,
        requestedDate: _selectedDate,
        timeSlot:         '',       // admin assign করবে পরে
        requestedTimeSlot: '',      // slot selection নেই
        reason: _reasonCtrl.text.trim(),
        notes:  _notesCtrl.text.trim(),
        status: 'pending',
        patientName: patientName,
        doctorName:  _selectedDoctor!.fullName,
      );

      await _db.createAppointment(appointment);

      if (mounted) {
        Navigator.pop(context);
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _snack('Failed to book appointment: $e');
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: _C.success, size: 28),
            SizedBox(width: 10),
            Expanded(child: Text('Request Submitted!')),
          ],
        ),
        content: const Text(
          'Your appointment request has been received. '
              'Admin will review and confirm your exact time slot shortly.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('OK',
                style: TextStyle(
                    color: _C.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}


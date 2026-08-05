import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hospital_management_app/services/auth_service.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:hospital_management_app/models/doctor.dart';
import 'package:hospital_management_app/models/appointment.dart';
import 'package:hospital_management_app/models/patient.dart';
import 'package:hospital_management_app/screens/doctor/prescription_screen.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../utils/constants.dart';

class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard>
    with TickerProviderStateMixin {
  final DatabaseService _databaseService = DatabaseService();
  int _selectedIndex = 0;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    _fadeController.reset();
    setState(() => _selectedIndex = index);
    _fadeController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('User not logged in')),
      );
    }

    final List<Widget> pages = [
      _buildHome(currentUser.uid),
      _buildAppointments(currentUser.uid),
      _buildPatients(currentUser.uid),
      _buildProfile(currentUser.uid),
    ];

    return Scaffold(
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ==================== BOTTOM NAV ====================
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onTabChanged,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF00897B).withValues(alpha: 0.1),
        elevation: 0,
        height: 64,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: Color(0xFF00695C)),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon:
            Icon(Icons.calendar_today, color: Color(0xFF00695C)),
            label: 'Appointments',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people, color: Color(0xFF00695C)),
            label: 'Patients',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Color(0xFF00695C)),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // ==================== APP BAR ====================
  PreferredSizeWidget _buildAppBar({
    required String title,
    List<Widget>? actions,
    PreferredSizeWidget? bottom,
  }) {
    return AppBar(
      backgroundColor: const Color(0xFF00897B),
      elevation: 0,
      centerTitle: false,
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
      actions: actions,
      bottom: bottom,
    );
  }

  Widget _buildAppBarIconButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }

  // ==================== HOME SCREEN ====================
  Widget _buildHome(String doctorId) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: _buildAppBar(
        title: 'Doctor Dashboard',
        actions: [
          _buildAppBarIconButton(
            icon: Icons.notifications_outlined,
            onPressed: () {},
          ),
          const SizedBox(width: 4),
          _buildAppBarIconButton(
            icon: Icons.logout_rounded,
            onPressed: () async => context.read<AuthService>().signOut(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<Doctor?>(
        future: _databaseService.getDoctor(doctorId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _buildErrorState(() => setState(() {}));
          }
          final doctor = snapshot.data;
          if (doctor == null) {
            return _buildErrorState(() => setState(() {}),
                message: 'Doctor data not found');
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                _buildWelcomeCard(doctor),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle("Today's Overview"),
                      const SizedBox(height: 14),
                      _buildTodayStats(doctorId),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const _SectionTitle("Today's Appointments"),
                          TextButton(
                            onPressed: () => _onTabChanged(1),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF00897B),
                              padding:
                              const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text('See All',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildTodayAppointments(doctorId),
                      const SizedBox(height: 24),
                      const _SectionTitle('Weekly Appointments'),
                      const SizedBox(height: 14),
                      _buildWeeklyChartCard(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorState(VoidCallback onRetry, {String? message}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline_rounded,
                size: 48, color: Colors.red),
          ),
          const SizedBox(height: 16),
          Text(message ?? 'Something went wrong',
              style:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ==================== WELCOME CARD ====================
  Widget _buildWelcomeCard(Doctor doctor) {
    final statusColor = doctor.status == 'available'
        ? Colors.green
        : doctor.status == 'busy'
        ? Colors.orange
        : Colors.red;
    final statusLabel = doctor.status == 'available'
        ? 'Available'
        : doctor.status == 'busy'
        ? 'Busy'
        : 'Offline';

    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(10)),
              gradient: LinearGradient(
                colors: [Color(0xFF005A50), Color(0xFF00897B), Color(0xFF26A69A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back,',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  'Dr. ${doctor.fullName}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  doctor.specialization,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStatusChip(statusLabel, statusColor),
                    const SizedBox(width: 10),
                    Material(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _updateStatus(doctor),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.edit_rounded,
                                  size: 14, color: Colors.white),
                              SizedBox(width: 5),
                              Text('Change Status',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: -20,
          right: -20,
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          right: 50,
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12)),
        ],
      ),
    );
  }

  // ==================== TODAY STATS ====================
  Widget _buildTodayStats(String doctorId) {
    return StreamBuilder<List<Appointment>>(
      stream: _databaseService.getTodayAppointments(doctorId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final appointments = snapshot.data ?? [];
        final completed =
            appointments.where((a) => a.status == 'completed').length;
        final pending =
            appointments.where((a) => a.status == 'scheduled').length;

        return Row(
          children: [
            Expanded(
              child: _buildStatCard('Total', appointments.length.toString(),
                  Icons.calendar_today_rounded, const Color(0xFF1976D2)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatCard('Completed', completed.toString(),
                  Icons.check_circle_rounded, Colors.green.shade600),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatCard('Pending', pending.toString(),
                  Icons.pending_rounded, Colors.orange.shade600),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  // ==================== TODAY APPOINTMENTS ====================
  Widget _buildTodayAppointments(String doctorId) {
    return StreamBuilder<List<Appointment>>(
      stream: _databaseService.getTodayAppointments(doctorId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ));
        }
        final appointments =
        (snapshot.data ?? []).where((a) => a.status != 'cancelled').toList();
        if (appointments.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.07),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.event_available_rounded,
                      size: 36, color: Colors.teal.shade300),
                ),
                const SizedBox(height: 12),
                Text('No appointments today',
                    style:
                    TextStyle(fontSize: 15, color: Colors.grey[500])),
              ],
            ),
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: appointments.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _buildAppointmentCard(appointments[i]),
        );
      },
    );
  }

  // ==================== WEEKLY CHART ====================
  Widget _buildWeeklyChartCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SizedBox(
        height: 180,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: 12,
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  const days = [
                    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
                  ];
                  return BarTooltipItem(
                    '${days[group.x]}\n${rod.toY.toInt()}',
                    const TextStyle(color: Colors.white, fontSize: 12),
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    const days = [
                      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
                    ];
                    if (value.toInt() >= 0 &&
                        value.toInt() < days.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(days[value.toInt()],
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[500])),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (value, meta) => Text(
                    value.toInt().toString(),
                    style:
                    TextStyle(fontSize: 11, color: Colors.grey[400]),
                  ),
                ),
              ),
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: FlGridData(
              show: true,
              horizontalInterval: 3,
              getDrawingHorizontalLine: (value) => FlLine(
                color: Colors.grey.shade100,
                strokeWidth: 1,
              ),
              drawVerticalLine: false,
            ),
            borderData: FlBorderData(show: false),
            barGroups: List.generate(7, (index) {
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: (index + 1) * 1.5,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF26A69A), Color(0xFF00695C)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    width: 18,
                    borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  // ==================== APPOINTMENT CARD ====================
  Widget _buildAppointmentCard(Appointment appointment) {
    return FutureBuilder<Patient?>(
      future: _databaseService.getPatient(appointment.patientId),
      builder: (context, patientSnapshot) {
        return FutureBuilder<Doctor?>(
          future: _databaseService.getDoctor(appointment.doctorId),
          builder: (context, doctorSnapshot) {
            final patient = patientSnapshot.data;
            final doctor = doctorSnapshot.data;

            // Permission চেক করুন
            final canPrescribe = doctor != null
                ? appointment.canPrescribe(doctor)
                : false;

            final statusColor = _getStatusColor(appointment.status);
            final initial = patient?.firstName.isNotEmpty == true
                ? patient!.firstName[0].toUpperCase()
                : '?';

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: statusColor.withValues(alpha: 0.2), width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: InkWell(
                onTap: () => _viewAppointmentDetails(appointment, patient),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Avatar
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  statusColor.withValues(alpha: 0.75),
                                  statusColor
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  patient?.fullName ?? 'Loading...',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDark,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Icon(Icons.access_time_rounded,
                                        size: 12, color: Colors.grey[500]),
                                    const SizedBox(width: 4),
                                    Text(
                                      appointment.timeSlot,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[500]),
                                    ),
                                    if (patient?.age != null) ...[
                                      const SizedBox(width: 10),
                                      Icon(Icons.person_outline_rounded,
                                          size: 12, color: Colors.grey[500]),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${patient!.age} yrs',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[500]),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _buildStatusBadge(
                                  _getStatusText(appointment.status),
                                  statusColor),
                              const SizedBox(height: 4),
                              if (canPrescribe && appointment.status == 'scheduled')
                                _buildPopupMenu(appointment, patient)
                              else
                                Icon(Icons.lock_outline_rounded,
                                    size: 18, color: Colors.grey[400]),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(color: Colors.grey.shade100, height: 1),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.medical_information_outlined,
                              size: 14, color: Colors.grey[500]),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Reason for Visit',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[500],
                                      fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  appointment.reason,
                                  style: const TextStyle(
                                      fontSize: 13, color: AppColors.textDark),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (appointment.status == 'scheduled') ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _viewAppointmentDetails(appointment, patient),
                                icon:
                                const Icon(Icons.info_outline_rounded, size: 15),
                                label: const Text('Details'),
                                style: OutlinedButton.styleFrom(
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 8),
                                  side: BorderSide(color: Colors.grey.shade300),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: (patient != null && canPrescribe)
                                    ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PrescriptionScreen(
                                      appointment: appointment,
                                      patient: patient,
                                    ),
                                  ),
                                )
                                    : null,
                                icon: const Icon(Icons.play_arrow_rounded,
                                    size: 15),
                                label: const Text('Start'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00897B),
                                  disabledBackgroundColor: Colors.grey[300],
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        // সতর্কতা বার্তা যদি permission না থাকে
                        if (!canPrescribe)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.orange.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.info_rounded,
                                      size: 14, color: Colors.orange),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _getPrescriptionBlockReason(
                                          appointment, doctor),
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.orange[700]),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: color,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildPopupMenu(Appointment appointment, Patient? patient) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded,
          color: Colors.grey[500], size: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (_) => [
        if (appointment.status == 'scheduled')
          _buildPopupItem(
              'start', 'Start Consultation', Icons.play_arrow_rounded,
              Colors.green),
        if (appointment.status == 'scheduled')
          _buildPopupItem('cancel', 'Cancel', Icons.cancel_outlined,
              Colors.red),
        _buildPopupItem('view', 'View Details',
            Icons.visibility_outlined, AppColors.primaryBlue),
      ],
      onSelected: (value) {
        if (value == 'start' && patient != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PrescriptionScreen(
                  appointment: appointment, patient: patient),
            ),
          );
        } else if (value == 'cancel') {
          _cancelAppointment(appointment);
        } else if (value == 'view') {
          _viewAppointmentDetails(appointment, patient);
        }
      },
    );
  }

  PopupMenuItem<String> _buildPopupItem(
      String value, String label, IconData icon, Color color) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  // ==================== PRESCRIPTION BLOCK REASON ====================
  String _getPrescriptionBlockReason(Appointment appointment, Doctor? doctor) {
    if (doctor == null) {
      return 'Doctor information not found';
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final appointmentDate = DateTime(
      appointment.appointmentDate.year,
      appointment.appointmentDate.month,
      appointment.appointmentDate.day,
    );

    // Check date
    if (appointmentDate != today) {
      if (appointmentDate.isBefore(today)) {
        return 'Cannot prescribe for past appointments';
      } else {
        return 'Can only prescribe on appointment date';
      }
    }

    // Check status
    if (!['scheduled', 'approved', 'confirmed'].contains(appointment.status)) {
      return 'Appointment status is ${appointment.status}';
    }

    // Check working hours
    try {
      final startParts = doctor.startTime.split(':');
      final endParts = doctor.endTime.split(':');

      final startTime = DateTime(
        now.year, now.month, now.day,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
      );

      final endTime = DateTime(
        now.year, now.month, now.day,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
      );

      if (now.isBefore(startTime)) {
        return 'Not within working hours (starts at ${doctor.startTime})';
      }
      if (now.isAfter(endTime)) {
        return 'Working hours ended (ended at ${doctor.endTime})';
      }
    } catch (e) {
      return 'Working hours configuration error';
    }

    return 'Cannot start prescription';
  }

  // ==================== APPOINTMENT DETAILS BOTTOM SHEET ====================
  void _viewAppointmentDetails(
      Appointment appointment, Patient? patient) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) {
          final statusColor = _getStatusColor(appointment.status);
          return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius:
                BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Handle
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Appointment Details',
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textDark)),
                              Text(
                                'ID: ${appointment.id.substring(0, 8)}...',
                                style: TextStyle(
                                    fontSize: 11, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                          style: IconButton.styleFrom(
                              backgroundColor: Colors.grey.shade100),
                        ),
                      ],
                    ),
                  ),
                  Divider(color: Colors.grey.shade100, height: 1),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Status badge centered
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: statusColor, width: 1.5),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(_getStatusIcon(appointment.status),
                                      color: statusColor, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    _getStatusText(appointment.status),
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: statusColor),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 22),
                          _buildSheetSection(
                              'Patient Information', Icons.person_rounded),
                          const SizedBox(height: 12),
                          _buildDetailCard([
                            _buildDetailRow('Name',
                                patient?.fullName ?? '—', Icons.badge_outlined),
                            _buildDetailRow('Age',
                                patient != null ? '${patient.age} years' : '—',
                                Icons.cake_outlined),
                            _buildDetailRow(
                                'Gender', patient?.gender ?? '—',
                                Icons.person_outline_rounded),
                            _buildDetailRow('Blood Group',
                                patient?.bloodGroup ?? '—',
                                Icons.bloodtype_outlined),
                            _buildDetailRow(
                                'Phone', patient?.phone ?? '—',
                                Icons.phone_outlined),
                          ]),
                          const SizedBox(height: 22),
                          _buildSheetSection('Appointment Information',
                              Icons.calendar_today_rounded),
                          const SizedBox(height: 12),
                          _buildDetailCard([
                            _buildDetailRow(
                                'Date',
                                DateFormat('EEEE, MMMM d, yyyy')
                                    .format(appointment.appointmentDate),
                                Icons.event_rounded),
                            _buildDetailRow('Time', appointment.timeSlot,
                                Icons.access_time_rounded),
                            _buildDetailRow('Status',
                                _getStatusText(appointment.status),
                                Icons.info_outline_rounded,
                                valueColor: statusColor),
                          ]),
                          const SizedBox(height: 22),
                          _buildSheetSection(
                              'Medical Information',
                              Icons.medical_information_outlined),
                          const SizedBox(height: 12),
                          _buildInfoBox('Reason for Visit', appointment.reason,
                              Icons.medical_services_outlined,
                              const Color(0xFF1976D2)),
                          if (appointment.notes != null &&
                              appointment.notes!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _buildInfoBox('Additional Notes',
                                appointment.notes!,
                                Icons.note_outlined, Colors.orange),
                          ],
                          if (patient != null) ...[
                            const SizedBox(height: 22),
                            _buildSheetSection(
                                'Medical History', Icons.history_rounded),
                            const SizedBox(height: 12),
                            if (patient.allergies.isNotEmpty)
                              _buildChipSection(
                                  'Allergies', patient.allergies, Colors.red),
                            if (patient.chronicConditions.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              _buildChipSection('Chronic Conditions',
                                  patient.chronicConditions, Colors.orange),
                            ],
                          ],
                          const SizedBox(height: 28),
                          if (appointment.status == 'scheduled') ...[
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: patient != null
                                    ? () {
                                  Navigator.pop(context);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PrescriptionScreen(
                                        appointment: appointment,
                                        patient: patient,
                                      ),
                                    ),
                                  );
                                }
                                    : null,
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('Start Consultation'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00897B),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _showRescheduleDialog(appointment);
                                    },
                                    icon: const Icon(
                                        Icons.edit_calendar_rounded,
                                        size: 16),
                                    label: const Text('Reschedule'),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(12)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _cancelAppointment(appointment);
                                    },
                                    icon: const Icon(
                                        Icons.cancel_outlined, size: 16),
                                    label: const Text('Cancel'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(
                                          color: Colors.red, width: 0.8),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(12)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              )
          );
        },
      ),
    );
  }

  Widget _buildSheetSection(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF00897B).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF00695C)),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailCard(List<Widget> rows) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1)
              Divider(height: 1, color: Colors.grey.shade100),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon,
      {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[400]),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Text(label,
                style: TextStyle(fontSize: 13, color: Colors.grey[600])),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textDark,
              ),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox(
      String title, String content, IconData icon, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 7),
              Text(title,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: color)),
            ],
          ),
          const SizedBox(height: 8),
          Text(content,
              style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textDark,
                  height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildChipSection(
      String title, List<String> items, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600])),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items
              .map((item) => Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border:
              Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Text(item,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color)),
          ))
              .toList(),
        ),
      ],
    );
  }

  // ==================== APPOINTMENTS SCREEN ====================
  Widget _buildAppointments(String doctorId) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: _buildAppBar(
          title: 'Appointments',
          bottom: TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
            labelStyle: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 13),
            tabs: const [
              Tab(text: 'Upcoming'),
              Tab(text: 'Today'),
              Tab(text: 'Past'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildAppointmentList(doctorId, 'upcoming'),
            _buildAppointmentList(doctorId, 'today'),
            _buildAppointmentList(doctorId, 'past'),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentList(String doctorId, String type) {
    return StreamBuilder<List<Appointment>>(
      stream: _databaseService.getDoctorAppointments(doctorId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState(
              'No appointments found', Icons.event_available_rounded);
        }

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final tomorrow = today.add(const Duration(days: 1));

        List<Appointment> filtered;
        if (type == 'upcoming') {
          filtered = snapshot.data!
              .where((a) =>
          (a.status == 'approved' ||
              a.status == 'scheduled' ||
              a.status == 'confirmed') &&
              a.appointmentDate.isAfter(DateTime.now()))
              .toList();
        } else if (type == 'today') {
          filtered = snapshot.data!
              .where((a) =>
          !a.appointmentDate
              .isBefore(today.subtract(const Duration(seconds: 1))) &&
              a.appointmentDate.isBefore(tomorrow) &&
              a.status != 'cancelled')
              .toList();
        } else {
          filtered = snapshot.data!
              .where((a) =>
          a.appointmentDate.isBefore(today) ||
              a.status == 'completed')
              .toList();
        }

        if (filtered.isEmpty) {
          return _buildEmptyState(
              'No $type appointments', Icons.event_available_rounded);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (_, i) {
            final apt = filtered[i];
            return FutureBuilder<Patient?>(
              future: _databaseService.getPatient(apt.patientId),
              builder: (_, patientSnap) {
                return FutureBuilder<Doctor?>(
                  future: _databaseService.getDoctor(apt.doctorId),
                  builder: (_, doctorSnap) {
                    final patient = patientSnap.data;
                    final doctor = doctorSnap.data;
                    final statusColor = _getStatusColor(apt.status);
                    final initial = patient?.firstName.isNotEmpty == true
                        ? patient!.firstName[0].toUpperCase()
                        : '?';

                    // ============ PERMISSION CHECK ============
                    final canPrescribe = doctor != null && apt.canPrescribe(doctor);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade100),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              initial,
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          patient?.fullName ?? 'Loading...',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(Icons.calendar_today_rounded,
                                    size: 11, color: Colors.grey[500]),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('MMM d, y')
                                      .format(apt.appointmentDate),
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.grey[500]),
                                ),
                                const SizedBox(width: 8),
                                Icon(Icons.access_time_rounded,
                                    size: 11, color: Colors.grey[500]),
                                const SizedBox(width: 4),
                                Text(apt.timeSlot,
                                    style: TextStyle(
                                        fontSize: 11, color: Colors.grey[500])),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              apt.reason,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[500]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        trailing: type == 'past'
                            ? _buildStatusBadge(apt.status, statusColor)
                            : (patient != null && canPrescribe)
                            ? IconButton(
                          icon: const Icon(
                              Icons.arrow_forward_rounded,
                              color: Color(0xFF00897B)),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PrescriptionScreen(
                                  appointment: apt,
                                  patient: patient),
                            ),
                          ),
                        )
                            : Tooltip(
                          message: doctor != null
                              ? apt.getPrescriptionBlockReason(doctor)
                              : 'Doctor info not found',
                          child: Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                            color: Colors.grey[400],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.07),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: Colors.teal.shade300),
          ),
          const SizedBox(height: 16),
          Text(message,
              style: TextStyle(fontSize: 16, color: Colors.grey[500])),
        ],
      ),
    );
  }

  // ==================== PATIENTS SCREEN ====================
  Widget _buildPatients(String doctorId) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: _buildAppBar(
        title: 'My Patients',
        actions: [
          _buildAppBarIconButton(
            icon: Icons.search_rounded,
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<Appointment>>(
        stream: _databaseService.getDoctorAppointments(doctorId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState(
                'No patients found', Icons.people_outline_rounded);
          }

          final patientIds = snapshot.data!
              .map((a) => a.patientId)
              .toSet()
              .toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: patientIds.length,
            itemBuilder: (_, i) {
              return FutureBuilder<Patient?>(
                future: _databaseService.getPatient(patientIds[i]),
                builder: (_, patSnap) {
                  if (!patSnap.hasData) return const SizedBox();
                  final patient = patSnap.data!;
                  final patientAppointments = snapshot.data!
                      .where((a) => a.patientId == patient.id)
                      .toList();

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade100),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        childrenPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF00897B).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              patient.firstName[0].toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFF00695C),
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                        title: Text(patient.fullName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 3),
                            Text(
                              '${patient.age} yrs · ${patient.gender} · ${patient.bloodGroup}',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[500]),
                            ),
                            Text(
                              '${patientAppointments.length} total visits',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[500]),
                            ),
                          ],
                        ),
                        children: [
                          Container(
                            margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade100),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildPatientInfoRow(
                                    'Phone', patient.phone,
                                    Icons.phone_outlined),
                                _buildPatientInfoRow(
                                    'Email', patient.email,
                                    Icons.email_outlined),
                                _buildPatientInfoRow(
                                    'Address', patient.address,
                                    Icons.location_on_outlined),
                                if (patient.allergies.isNotEmpty)
                                  _buildPatientInfoRow(
                                      'Allergies',
                                      patient.allergies.join(', '),
                                      Icons.warning_amber_rounded,
                                      color: Colors.red),
                                if (patient.chronicConditions.isNotEmpty)
                                  _buildPatientInfoRow(
                                      'Chronic Conditions',
                                      patient.chronicConditions.join(', '),
                                      Icons.medical_services_outlined,
                                      color: Colors.orange),
                                const SizedBox(height: 12),
                                Text('Recent Appointments',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.grey[700])),
                                const SizedBox(height: 8),
                                ...patientAppointments.take(3).map((apt) {
                                  return Container(
                                    margin:
                                    const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                      BorderRadius.circular(8),
                                      border: Border.all(
                                          color: Colors.grey.shade200),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          DateFormat('MMM d, y').format(
                                              apt.appointmentDate),
                                          style: const TextStyle(
                                              fontSize: 12),
                                        ),
                                        _buildStatusBadge(apt.status,
                                            _getStatusColor(apt.status)),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPatientInfoRow(String label, String value, IconData icon,
      {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              size: 15, color: color ?? Colors.grey[500]),
          const SizedBox(width: 8),
          Text('$label: ',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: Colors.grey[700])),
          Expanded(
            child: Text(value,
                style:
                TextStyle(fontSize: 12, color: color ?? Colors.grey[600]),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  // ==================== PROFILE SCREEN ====================
  Widget _buildProfile(String doctorId) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: _buildAppBar(
        title: 'My Profile',
        actions: [
          _buildAppBarIconButton(
            icon: Icons.edit_rounded,
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<Doctor?>(
        future: _databaseService.getDoctor(doctorId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final doctor = snapshot.data;
          if (doctor == null) {
            return _buildErrorState(() => setState(() {}),
                message: 'Doctor data not found');
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                // Profile header
                Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 50),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF005A50),
                            Color(0xFF00897B),
                            Color(0xFF26A69A)
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    Positioned(
                      top: -20,
                      right: -20,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.05),
                        ),
                      ),
                    ),
                  ],
                ),
                Transform.translate(
                  offset: const Offset(0, -40),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        // Avatar
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              doctor.firstName[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00695C),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Dr. ${doctor.fullName}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          doctor.specialization,
                          style: TextStyle(
                              fontSize: 14, color: Colors.grey[500]),
                        ),
                        const SizedBox(height: 20),
                        // Cards
                        _buildProfileCard(
                          'Professional Information',
                          Icons.work_outline_rounded,
                          [
                            _buildProfileRow(
                                'License Number', doctor.licenseNumber),
                            _buildProfileRow(
                                'Qualification', doctor.qualification),
                            _buildProfileRow('Experience',
                                '${doctor.experienceYears} years'),
                            _buildProfileRow('Consultation Fee',
                                '৳${doctor.consultationFee.toStringAsFixed(2)}'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildProfileCard(
                          'Contact Information',
                          Icons.contact_mail_outlined,
                          [
                            _buildProfileRow('Email', doctor.email),
                            _buildProfileRow('Phone', doctor.phone),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildProfileCard(
                          'Schedule',
                          Icons.schedule_rounded,
                          [
                            _buildProfileRow('Working Days',
                                doctor.availableDays.join(', ')),
                            _buildProfileRow('Working Hours',
                                '${doctor.startTime} – ${doctor.endTime}'),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileCard(
      String title, IconData icon, List<Widget> rows) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00897B).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child:
                  Icon(icon, size: 16, color: const Color(0xFF00695C)),
                ),
                const SizedBox(width: 10),
                Text(title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade100),
          ...rows,
        ],
      ),
    );
  }

  Widget _buildProfileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(label,
                style: TextStyle(fontSize: 13, color: Colors.grey[500])),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== DIALOGS ====================
  void _updateStatus(Doctor doctor) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Update Status', style: TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStatusOption(
                doctor, 'available', 'Available', Colors.green,
                Icons.check_circle_rounded),
            _buildStatusOption(
                doctor, 'busy', 'Busy', Colors.orange,
                Icons.pending_rounded),
            _buildStatusOption(
                doctor, 'offline', 'Offline', Colors.red,
                Icons.cancel_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusOption(Doctor doctor, String status, String label,
      Color color, IconData icon) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onTap: () async {
        await _databaseService.updateDoctorStatus(doctor.id, status);
        if (mounted) {
          Navigator.pop(context);
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Status updated to $label'),
              backgroundColor: color,
            ),
          );
        }
      },
    );
  }

  void _cancelAppointment(Appointment appointment) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.cancel_outlined, color: Colors.red, size: 20),
          SizedBox(width: 8),
          Text('Cancel Appointment', style: TextStyle(fontSize: 16)),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Are you sure you want to cancel?'),
            const SizedBox(height: 12),
            TextFormField(
              controller: reasonCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Reason (patient will see this)',
                filled: true,
                fillColor: const Color(0xFFF0F4F9),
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
              await _databaseService.cancelAppointment(
                appointmentId: appointment.id,
                cancelledBy: 'doctor',
                reason: reasonCtrl.text.trim().isEmpty
                    ? 'Cancelled by doctor'
                    : reasonCtrl.text.trim(),
              );
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Appointment cancelled'),
                  backgroundColor: Colors.red,
                ));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }

  void _showRescheduleDialog(Appointment appointment) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reschedule Appointment'),
        content: const Text(
            'Contact the patient to reschedule this appointment.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ==================== HELPERS ====================
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'scheduled':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'confirmed':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'scheduled':
        return 'Scheduled';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'confirmed':
        return 'Confirmed';
      default:
        return status;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'scheduled':
        return Icons.schedule_rounded;
      case 'completed':
        return Icons.check_circle_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      case 'confirmed':
        return Icons.verified_rounded;
      default:
        return Icons.info_rounded;
    }
  }
}

// ==================== HELPER WIDGET ====================
class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppColors.textDark,
        letterSpacing: 0.2,
      ),
    );
  }
}
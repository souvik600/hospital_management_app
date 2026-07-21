import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hospital_management_app/services/auth_service.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:hospital_management_app/models/appointment.dart';
import 'package:hospital_management_app/models/patient.dart';
import 'package:hospital_management_app/models/billing.dart';
import 'package:hospital_management_app/screens/patient/appointment_booking.dart';
import 'package:hospital_management_app/screens/patient/patient_profile.dart';
import 'package:hospital_management_app/screens/patient/find_doctor_screen.dart';
import 'package:hospital_management_app/screens/patient/emergency_screen.dart';
import 'package:intl/intl.dart';
import '../../models/prescription.dart';
import '../../services/pdf_service.dart';
import '../../utils/constants.dart';
import '../ai_doctor/ai_doctor_chat_screen.dart';

class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard>
    with TickerProviderStateMixin {
  final DatabaseService _databaseService = DatabaseService();
  int _selectedIndex = 0;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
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
      _buildPrescriptions(currentUser.uid),
      _buildBills(currentUser.uid),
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
        indicatorColor: AppColors.primaryBlue.withValues(alpha: 0.1),
        elevation: 0,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppColors.primaryBlue),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today, color: AppColors.primaryBlue),
            label: 'Appointments',
          ),
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication, color: AppColors.primaryBlue),
            label: 'Prescriptions',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_outlined),
            selectedIcon: Icon(Icons.receipt, color: AppColors.primaryBlue),
            label: 'Bills',
          ),
        ],
      ),
    );
  }

  // ==================== HOME SCREEN ====================
  Widget _buildHome(String userId) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: _buildAppBar(
        title: 'Patient Dashboard',
        actions: [
          _buildAppBarIconButton(
            icon: Icons.person_outline_rounded,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PatientProfile()),
            ),
          ),
          const SizedBox(width: 4),
          _buildAppBarIconButton(
            icon: Icons.logout_rounded,
            onPressed: () async => context.read<AuthService>().signOut(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<Patient?>(
        future: _databaseService.getPatient(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _buildErrorState(() => setState(() {}));
          }
          final patient = snapshot.data;
          if (patient == null) {
            return const Center(child: Text('Patient data not found'));
          }
          return SingleChildScrollView(
            child: Column(
              children: [
                _buildWelcomeCard(patient),
                const SizedBox(height: 24),
                _buildQuickActionsSection(),
                const SizedBox(height: 24),
                _buildUpcomingAppointmentsSection(userId),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar({
    required String title,
    List<Widget>? actions,
  }) {
    return AppBar(
      backgroundColor: AppColors.primaryBlue,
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
      actions: actions,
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

  Widget _buildErrorState(VoidCallback onRetry) {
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
          const Text('Something went wrong',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  // ==================== WELCOME CARD ====================
  Widget _buildWelcomeCard(Patient patient) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 0),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(10)),
              gradient: LinearGradient(
                colors: AppColors.primaryGradient,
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
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  patient.fullName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildWelcomeChip(
                      Icons.badge_outlined,
                      'ID: ${patient.id.substring(0, 8)}',
                    ),
                    _buildWelcomeChip(
                      Icons.bloodtype_outlined,
                      patient.bloodGroup,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Decorative circles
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

  Widget _buildWelcomeChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== QUICK ACTIONS ====================
  Widget _buildQuickActionsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2, // হাইট কমিয়ে স্লিম করার জন্য অনুপাত পরিবর্তন করা হয়েছে
            children: [
              _buildQuickActionCard(
                label: 'Book Appointment',
                imagePath: 'assets/images/appointment.png', // আপনার ইমেজ পাথ দিন
                fallbackEmoji: '📅',
                gradient: [const Color(0xFFEBF4FF), const Color(0xFFD6E4FF)],
                textColor: const Color(0xFF1890FF),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AppointmentBooking()),
                ),
              ),
              _buildQuickActionCard(
                label: 'Find Doctor',
                imagePath: 'assets/images/find_doctor.png',
                fallbackEmoji: '🔍',
                gradient: [const Color(0xFFE8F5E9), const Color(0xFFC8E6C9)],
                textColor: const Color(0xFF2E7D32),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FindDoctorScreen()),
                ),
              ),
              _buildQuickActionCard(
                label: 'AI Doctor',
                imagePath: 'assets/images/ai_doctor.png',
                fallbackEmoji: '🤖',
                gradient: [const Color(0xFFFFF3E0), const Color(0xFFFFE0B2)],
                textColor: const Color(0xFFE65100),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DoctorChatScreen()),
                ),
              ),
              _buildQuickActionCard(
                label: 'Emergency',
                imagePath: 'assets/images/emergency.png',
                fallbackEmoji: '🚑',
                gradient: [const Color(0xFFFFEBEE), const Color(0xFFFFCDD2)],
                textColor: const Color(0xFFC62828),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EmergencyScreen()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required String label,
    required String imagePath, // ইমেজের পাথ (যেমন: 'assets/images/doctor.png')
    required String fallbackEmoji, // ইমেজ লোড না হলে ব্যাকআপ ইমোজি
    required List<Color> gradient,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: gradient[0],
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 4,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                Positioned(
                  right: -15,
                  top: -15,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [gradient[0].withValues(alpha: 0.2), gradient[1].withValues(alpha: 0.05)],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: gradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Image.asset(
                            imagePath,
                            width: 26,
                            height: 26,
                            fit: BoxFit.contain,
                            // ইমেজ ফাইল না থাকলে বা ইরর হলে ইমোজি দেখাবে
                            errorBuilder: (context, error, stackTrace) {
                              return Text(
                                fallbackEmoji,
                                style: const TextStyle(fontSize: 20),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            letterSpacing: -0.1,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== UPCOMING APPOINTMENTS ====================
  Widget _buildUpcomingAppointmentsSection(String userId) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Upcoming Appointments',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                  letterSpacing: 0.1,
                ),
              ),
              TextButton(
                onPressed: () => _onTabChanged(1),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Row(
                  children: [
                    Text('View All', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_ios_rounded, size: 11),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          StreamBuilder<List<Appointment>>(
            stream: _databaseService.getPatientAppointments(userId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                );
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return _buildEmptyAppointmentsCard();
              }
              final upcoming = snapshot.data!
                  .where((apt) =>
              apt.status == 'pending' ||
                  ((apt.status == 'approved' ||
                      apt.status == 'scheduled' ||
                      apt.status == 'confirmed') &&
                      apt.appointmentDate.isAfter(DateTime.now())))
                  .take(3)
                  .toList();
              if (upcoming.isEmpty) return _buildEmptyAppointmentsCard();

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: upcoming.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _buildAppointmentPreviewCard(upcoming[i]),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAppointmentsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.calendar_today_outlined, size: 20, color: Colors.blue.shade400),
              const SizedBox(width: 10),
              Text(
                'No upcoming appointments',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AppointmentBooking()),
            ),
            icon: const Icon(Icons.add_rounded, size: 16, color: Colors.white),
            label: const Text(
              'Book Appointment',
              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentPreviewCard(Appointment appointment) {
    final isPast = appointment.appointmentDate.isBefore(DateTime.now()) &&
        appointment.status != 'completed' &&
        appointment.status != 'cancelled' &&
        appointment.status != 'pending';

    Color cardAccent;
    String statusLabel;
    if (appointment.status == 'pending') {
      cardAccent = Colors.orange;
      statusLabel = 'PENDING';
    } else if (isPast) {
      cardAccent = Colors.red;
      statusLabel = 'PAST';
    } else {
      cardAccent = _getStatusColor(appointment.status);
      statusLabel = appointment.status.toUpperCase();
    }

    final date = appointment.appointmentDate;
    final isApproved = appointment.status == 'approved' ||
        appointment.status == 'scheduled' ||
        appointment.status == 'confirmed';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 14, offset: const Offset(0, 4),
        )],
        border: Border.all(color: Colors.grey.shade100, width: 0.8),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Date box
                Container(
                  width: 54, height: 62,
                  decoration: BoxDecoration(
                    color: cardAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('MMM').format(date).toUpperCase(),
                        style: TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w800,
                          color: cardAccent, letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(DateFormat('d').format(date),
                          style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold,
                            color: AppColors.textDark, height: 1,
                          )),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FutureBuilder(
                        future: _databaseService.getDoctor(appointment.doctorId),
                        builder: (context, snap) {
                          if (snap.hasData) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Dr. ${snap.data!.fullName}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 14,
                                      color: AppColors.textDark,
                                    ),
                                    overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 2),
                                Text(snap.data!.specialization,
                                    style: TextStyle(fontSize: 12,
                                        color: Colors.grey.shade500)),
                              ],
                            );
                          }
                          return Container(width: 100, height: 14,
                              decoration: BoxDecoration(color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(4)));
                        },
                      ),
                      const SizedBox(height: 6),
                      // ★ Serial + Time
                      if (appointment.status == 'pending')
                        Row(children: [
                          Icon(Icons.hourglass_top_rounded,
                              size: 13, color: Colors.orange.shade400),
                          const SizedBox(width: 4),
                          const Text('Awaiting admin approval',
                              style: TextStyle(fontSize: 11, color: Colors.orange)),
                        ])
                      else if (isApproved)
                        FutureBuilder<int>(
                          future: _databaseService.getAppointmentSerial(
                              appointment.id,
                              appointment.doctorId,
                              appointment.appointmentDate),
                          builder: (ctx, snap) {
                            return Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  snap.hasData
                                      ? 'Serial: #${snap.data}'
                                      : 'Serial: --',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryBlue),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.access_time_rounded,
                                  size: 13, color: Colors.grey.shade400),
                              const SizedBox(width: 3),
                              Text(appointment.timeSlot,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w600)),
                            ]);
                          },
                        )
                      else
                        Row(children: [
                          Icon(Icons.access_time_rounded,
                              size: 13, color: Colors.grey.shade400),
                          const SizedBox(width: 4),
                          Text(appointment.timeSlot,
                              style: TextStyle(fontSize: 11,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500)),
                        ]),
                    ],
                  ),
                ),
                _buildStatusBadge(statusLabel, cardAccent),
              ],
            ),
          ),
          // Bottom banner
          if (appointment.status == 'pending')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline_rounded, size: 13, color: Colors.orange),
                SizedBox(width: 6),
                Text('Admin will assign your appointment time',
                    style: TextStyle(fontSize: 11, color: Colors.orange,
                        fontWeight: FontWeight.w500)),
              ]),
            )
          else if (isApproved && !isPast)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: Row(children: [
                const Icon(Icons.event_available_rounded,
                    size: 13, color: Colors.green),
                const SizedBox(width: 6),
                Text(
                  '${DateFormat('EEE, MMM d, y').format(appointment.appointmentDate)}  •  ${appointment.timeSlot}',
                  style: const TextStyle(fontSize: 11, color: Colors.green,
                      fontWeight: FontWeight.w600),
                ),
              ]),
            )
          else if (isPast)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                ),
                child: Row(children: [
                  const Icon(Icons.warning_rounded, size: 13, color: Colors.red),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text('Time has passed — please book a new appointment',
                        style: TextStyle(fontSize: 11, color: Colors.red,
                            fontWeight: FontWeight.w500)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const AppointmentBooking())),
                    child: const Text('Book Now',
                        style: TextStyle(fontSize: 11, color: Colors.red,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline)),
                  ),
                ]),
              ),
        ],
      ),
    );
  }


  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // ==================== APPOINTMENTS SCREEN ====================
  Widget _buildAppointments(String userId) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: _buildAppBar(
        title: 'My Appointments',
        actions: [
          _buildAppBarIconButton(
            icon: Icons.add_rounded,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AppointmentBooking()),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<Appointment>>(
          stream: _databaseService.getPatientAppointments(userId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.07),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.calendar_today_outlined,
                            size: 48, color: Colors.blue.shade300),
                      ),
                      const SizedBox(height: 16),
                      Text('No appointments found',
                          style: TextStyle(
                              fontSize: 16, color: Colors.grey[600])),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AppointmentBooking()),
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Book Your First Appointment'),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: snapshot.data!.length,
              itemBuilder: (_, i) =>
                  _buildAppointmentCard(snapshot.data![i]),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(Appointment appointment) {
    final statusColor = _getStatusColor(appointment.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          childrenPadding: EdgeInsets.zero,
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.medical_services_rounded,
                color: statusColor, size: 22),
          ),
          title: FutureBuilder(
            future: _databaseService.getDoctor(appointment.doctorId),
            builder: (context, snap) {
              if (snap.hasData) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dr. ${snap.data!.fullName}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      snap.data!.specialization,
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[500]),
                    ),
                  ],
                );
              }
              return const Text('Loading...');
            },
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 12, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(
                      '${DateFormat('MMM d, y').format(appointment.appointmentDate)}  •  ${appointment.timeSlot}',
                      style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                // ★ Serial row
                if (appointment.status == 'approved' ||
                    appointment.status == 'scheduled' ||
                    appointment.status == 'confirmed')
                  FutureBuilder<int>(
                    future: _databaseService.getAppointmentSerial(
                        appointment.id,
                        appointment.doctorId,
                        appointment.appointmentDate),
                    builder: (ctx, snap) => snap.hasData
                        ? Row(children: [
                      Icon(Icons.format_list_numbered_rounded,
                          size: 12, color: AppColors.primaryBlue),
                      const SizedBox(width: 4),
                      Text('Serial #${snap.data}',
                          style: TextStyle(
                              fontSize: 10,
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.w600)),
                    ])
                        : const SizedBox(),
                  ),
              ],
            ),
          ),
          trailing: _buildStatusBadge(appointment.status, statusColor),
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
                  _buildInfoRow(Icons.notes_rounded, 'Reason',
                      appointment.reason),
                  if (appointment.notes != null &&
                      appointment.notes!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildInfoRow(Icons.description_outlined, 'Notes',
                        appointment.notes!),
                  ],
                  // Past appointment warning
                  if (appointment.appointmentDate.isBefore(DateTime.now()) &&
                      appointment.status != 'completed' &&
                      appointment.status != 'cancelled' &&
                      appointment.status != 'pending') ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(children: [
                        const Icon(Icons.warning_rounded, color: Colors.red, size: 15),
                        const SizedBox(width: 8),
                        const Expanded(child: Text(
                          'This appointment time has passed.',
                          style: TextStyle(fontSize: 12, color: Colors.red),
                        )),
                        TextButton(
                          onPressed: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AppointmentBooking())),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                          ),
                          child: const Text('Book New',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ]),
                    ),
                  ],


                  if (appointment.status == 'pending') ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: const Row(children: [
                        Icon(Icons.hourglass_top_rounded, color: Colors.orange, size: 15),
                        SizedBox(width: 8),
                        Expanded(child: Text(
                          'Your request is pending. Admin will approve and set a time.',
                          style: TextStyle(fontSize: 12, color: Colors.orange),
                        )),
                      ]),
                    ),
                  ],
                  if (appointment.status == 'scheduled' &&
                      appointment.appointmentDate
                          .isAfter(DateTime.now())) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _cancelAppointment(appointment),
                            icon: const Icon(Icons.cancel_outlined,
                                size: 16),
                            label: const Text('Cancel'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(
                                  color: Colors.red, width: 0.8),
                              padding:
                              const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Reschedule feature coming soon')),
                              );
                            },
                            icon: const Icon(Icons.edit_calendar_rounded,
                                size: 16),
                            label: const Text('Reschedule'),
                            style: ElevatedButton.styleFrom(
                              padding:
                              const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.primaryBlue),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
              fontWeight: FontWeight.w600, fontSize: 13),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
        ),
      ],
    );
  }

  // ==================== PRESCRIPTIONS SCREEN ====================
  Widget _buildPrescriptions(String userId) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: _buildAppBar(title: 'My Prescriptions'),
      body: SafeArea(
        child: StreamBuilder(
          stream: _databaseService.getPatientPrescriptions(userId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.07),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.medication_outlined,
                          size: 48, color: Colors.green.shade300),
                    ),
                    const SizedBox(height: 16),
                    Text('No prescriptions found',
                        style: TextStyle(
                            fontSize: 16, color: Colors.grey[600])),
                  ],
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: snapshot.data!.length,
              itemBuilder: (_, i) =>
                  _buildPrescriptionCard(snapshot.data![i], userId),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPrescriptionCard(Prescription prescription, String userId) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          childrenPadding: EdgeInsets.zero,
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.medication_rounded,
                color: Colors.green, size: 22),
          ),
          title: Text(
            'Prescription #${prescription.id.substring(0, 8)}',
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 15),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                DateFormat('MMM d, y')
                    .format(prescription.prescribedDate),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
              Text(
                'Diagnosis: ${prescription.diagnosis}',
                style: const TextStyle(fontSize: 12),
                overflow: TextOverflow.ellipsis,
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
                  // Medicine pills
                  const Text(
                    'Medicines',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: prescription.medicines
                        .map((m) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue
                            .withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primaryBlue
                              .withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        m.name,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryBlue
                              .withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ))
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  // Medicine details
                  ...prescription.medicines.map((medicine) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            medicine.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _buildMedicineInfoRow(
                              Icons.medical_services_outlined,
                              'Dosage',
                              medicine.dosage),
                          _buildMedicineInfoRow(Icons.schedule_rounded,
                              'Frequency', medicine.frequency),
                          _buildMedicineInfoRow(
                              Icons.calendar_today_rounded,
                              'Duration',
                              '${medicine.duration} days'),
                          if (medicine.instructions != null)
                            _buildMedicineInfoRow(Icons.info_outline_rounded,
                                'Instructions', medicine.instructions!),
                        ],
                      ),
                    );
                  }).toList(),
                  if (prescription.additionalNotes != null) ...[
                    const SizedBox(height: 6),
                    const Text('Additional Notes:',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      prescription.additionalNotes!,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _previewPrescriptionPdf(
                              prescription, userId),
                          icon: const Icon(Icons.visibility_outlined,
                              size: 16),
                          label: const Text('Preview'),
                          style: OutlinedButton.styleFrom(
                            padding:
                            const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _downloadPrescriptionPdf(
                              prescription, userId),
                          icon: const Icon(Icons.download_rounded, size: 16),
                          label: const Text('Download'),
                          style: ElevatedButton.styleFrom(
                            padding:
                            const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _sharePrescriptionPdf(prescription, userId),
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share PDF'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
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
  }

  Widget _buildMedicineInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 13, color: Colors.grey[500]),
          const SizedBox(width: 6),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: DefaultTextStyle.of(context).style,
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: value,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== BILLS SCREEN ====================
  Widget _buildBills(String userId) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: _buildAppBar(title: 'Billing & Payments'),
      body: SafeArea(
        child: StreamBuilder(
          stream: _databaseService.getPatientBills(userId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.07),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.receipt_long_outlined,
                          size: 48, color: Colors.orange.shade300),
                    ),
                    const SizedBox(height: 16),
                    Text('No bills found',
                        style: TextStyle(
                            fontSize: 16, color: Colors.grey[600])),
                  ],
                ),
              );
            }

            final bills = snapshot.data!;
            final totalBilled = bills.fold<double>(
                0, (sum, b) => sum + b.totalAmount);
            final totalPending = bills
                .where((b) => b.paymentStatus != 'paid')
                .fold<double>(0, (sum, b) => sum + b.totalAmount);

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildBillSummaryCard(
                            label: 'Total Billed',
                            amount: totalBilled,
                            color: AppColors.primaryBlue,
                            icon: Icons.account_balance_wallet_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildBillSummaryCard(
                            label: 'Pending',
                            amount: totalPending,
                            color: Colors.orange.shade700,
                            icon: Icons.pending_actions_rounded,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (_, i) => _buildBillCard(bills[i]),
                      childCount: bills.length,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBillSummaryCard({
    required String label,
    required double amount,
    required Color color,
    required IconData icon,
  }) {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
          ),
          const SizedBox(height: 3),
          Text(
            '৳${amount.toStringAsFixed(2)}', // ✅ changed
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillCard(Billing bill) {
    final isPaid = bill.paymentStatus == 'paid';
    final statusColor = isPaid ? Colors.green : Colors.orange.shade700;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          childrenPadding: EdgeInsets.zero,
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isPaid
                  ? Icons.check_circle_rounded
                  : Icons.pending_rounded,
              color: statusColor,
              size: 22,
            ),
          ),
          title: Text(
            'Bill #${bill.id.substring(0, 8)}',
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 15),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 3),
              Text(
                DateFormat('MMM d, y').format(bill.billDate),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
              Text(
                '৳${bill.totalAmount.toStringAsFixed(2)}', // ✅ changed
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
          trailing: _buildStatusBadge(bill.paymentStatus, statusColor),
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
                  const Text('Bill Details',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 12),
                  _buildBillRow('Consultation Fee',
                      '৳${bill.consultationFee.toStringAsFixed(2)}'), // ✅ changed
                  ...bill.items.map((item) => _buildBillRow(
                    '${item.description} (×${item.quantity})',
                    '৳${item.total.toStringAsFixed(2)}', // ✅ changed
                  )),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  _buildBillRow('Subtotal',
                      '৳${bill.subtotal.toStringAsFixed(2)}'), // ✅ changed
                  _buildBillRow(
                      'Tax', '৳${bill.tax.toStringAsFixed(2)}'), // ✅ changed
                  if (bill.discount > 0)
                    _buildBillRow(
                      'Discount',
                      '-৳${bill.discount.toStringAsFixed(2)}', // ✅ changed
                      valueColor: Colors.green,
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  _buildBillRow(
                    'Total Amount',
                    '৳${bill.totalAmount.toStringAsFixed(2)}', // ✅ changed
                    isBold: true,
                    valueColor: AppColors.primaryBlue,
                  ),
                  if (!isPaid) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _showPaymentDialog(bill),
                        icon: const Icon(Icons.payment_rounded, size: 18),
                        label: const Text('Pay Now'),
                        style: ElevatedButton.styleFrom(
                          padding:
                          const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBillRow(
      String label,
      String value, {
        bool isBold = false,
        Color? valueColor,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight:
                isBold ? FontWeight.bold : FontWeight.normal,
                fontSize: isBold ? 14 : 13,
                color: Colors.grey[700],
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: valueColor ?? Colors.grey[800],
              fontSize: isBold ? 15 : 13,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== PDF ACTIONS ====================
  Future<void> _previewPrescriptionPdf(
      Prescription prescription, String userId) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
        const Center(child: CircularProgressIndicator()),
      );
      final patient = await _databaseService.getPatient(userId);
      final doctor =
      await _databaseService.getDoctorById(prescription.doctorId);
      if (patient == null || doctor == null) {
        throw Exception('Unable to fetch required data');
      }
      final pdf = await PdfService.generatePrescriptionPdf(
        prescription: prescription,
        doctor: doctor,
        patient: patient,
      );
      if (mounted) Navigator.pop(context);
      await PdfService.previewPdf(
          pdf, 'Prescription_${prescription.id.substring(0, 8)}');
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _showErrorSnackBar('Error: $e');
      }
    }
  }

  Future<void> _downloadPrescriptionPdf(
      Prescription prescription, String userId) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
        const Center(child: CircularProgressIndicator()),
      );
      final patient = await _databaseService.getPatient(userId);
      final doctor =
      await _databaseService.getDoctorById(prescription.doctorId);
      if (patient == null || doctor == null) {
        throw Exception('Unable to fetch required data');
      }
      final pdf = await PdfService.generatePrescriptionPdf(
        prescription: prescription,
        doctor: doctor,
        patient: patient,
      );
      final file = await PdfService.savePdf(
        pdf,
        'Prescription_${prescription.id.substring(0, 8)}_${DateFormat('yyyyMMdd').format(prescription.prescribedDate)}',
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('PDF Downloaded!',
                          style:
                          TextStyle(fontWeight: FontWeight.bold)),
                      Text(file.path,
                          style: const TextStyle(fontSize: 11),
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'OPEN',
              textColor: Colors.white,
              onPressed: () async => PdfService.previewPdf(
                  pdf,
                  'Prescription_${prescription.id.substring(0, 8)}'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _showErrorSnackBar('Error downloading PDF: $e');
      }
    }
  }

  Future<void> _sharePrescriptionPdf(
      Prescription prescription, String userId) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
        const Center(child: CircularProgressIndicator()),
      );
      final patient = await _databaseService.getPatient(userId);
      final doctor =
      await _databaseService.getDoctorById(prescription.doctorId);
      if (patient == null || doctor == null) {
        throw Exception('Unable to fetch required data');
      }
      final pdf = await PdfService.generatePrescriptionPdf(
        prescription: prescription,
        doctor: doctor,
        patient: patient,
      );
      if (mounted) Navigator.pop(context);
      await PdfService.sharePdf(
        pdf,
        'Prescription_${prescription.id.substring(0, 8)}_${DateFormat('yyyyMMdd').format(prescription.prescribedDate)}',
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _showErrorSnackBar('Error sharing PDF: $e');
      }
    }
  }


  // ==================== HELPER METHODS ====================
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _cancelAppointment(Appointment appointment) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.cancel_outlined, color: Colors.red, size: 22),
          SizedBox(width: 8),
          Text('Cancel Appointment', style: TextStyle(fontSize: 16)),
        ]),
        content: const Text('Are you sure you want to cancel this appointment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _databaseService.cancelAppointment(
                  appointmentId: appointment.id,
                  cancelledBy: 'patient',
                  reason: 'Cancelled by patient',
                );
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Appointment cancelled'),
                    backgroundColor: Colors.green,
                  ));
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  _showErrorSnackBar('Error: $e');
                }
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

  void _showPaymentDialog(Billing bill) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Select Payment Method'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPaymentOption(
              icon: Icons.credit_card_rounded,
              label: 'Credit / Debit Card',
              color: AppColors.primaryBlue,
              onTap: () {
                Navigator.pop(context);
                _processPayment(bill, 'card');
              },
            ),
            _buildPaymentOption(
              icon: Icons.account_balance_rounded,
              label: 'Bank Transfer',
              color: Colors.green,
              onTap: () {
                Navigator.pop(context);
                _processPayment(bill, 'bank');
              },
            ),
            _buildPaymentOption(
              icon: Icons.money_rounded,
              label: 'Cash',
              color: Colors.orange,
              onTap: () {
                Navigator.pop(context);
                _processPayment(bill, 'cash');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      trailing:
      Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onTap: onTap,
    );
  }

  void _processPayment(Billing bill, String paymentMethod) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Processing payment...',
                style: TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
    await Future.delayed(const Duration(seconds: 2));
    try {
      await _databaseService.updateBillPayment(
          bill.id, 'paid', paymentMethod);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white),
                SizedBox(width: 12),
                Text('Payment successful!'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _showErrorSnackBar('Payment failed: $e');
      }
    }
  }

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
      case 'pending':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
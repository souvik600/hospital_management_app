import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hospital_management_app/services/auth_service.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:hospital_management_app/models/patient.dart';
import 'package:hospital_management_app/models/doctor.dart';
import 'package:hospital_management_app/screens/admin/reports_screen.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import 'admin_appointments_screen.dart';

// =====================================================================
// StaffMember Model
// =====================================================================
class StaffMember {
  final String id;
  final String name;
  final String role;
  final String department;
  final String email;
  final String phone;
  final String status;
  final DateTime? joinDate;

  StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.department,
    this.email = '',
    this.phone = '',
    this.status = 'active',
    this.joinDate,
  });

  factory StaffMember.fromMap(Map<String, dynamic> data) {
    DateTime? joinDate;
    if (data['joinDate'] != null) {
      if (data['joinDate'] is Timestamp) {
        joinDate = (data['joinDate'] as Timestamp).toDate();
      } else if (data['joinDate'] is String) {
        joinDate = DateTime.tryParse(data['joinDate']);
      }
    }
    return StaffMember(
      id: data['id'] ?? '',
      name: data['name'] ?? data['firstName'] ?? 'Unknown',
      role: data['role'] ?? '',
      department: data['department'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      status: data['status'] ?? 'active',
      joinDate: joinDate,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'role': role,
    'department': department,
    'email': email,
    'phone': phone,
    'status': status,
    'userType': 'staff',
    'joinDate': joinDate != null ? Timestamp.fromDate(joinDate!) : null,
    'createdAt': FieldValue.serverTimestamp(),
  };
}

// =====================================================================
// AdminDashboard Widget
// =====================================================================
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  final DatabaseService _databaseService = DatabaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  int _selectedIndex = 0;
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  String _selectedPeriod = 'This Month';
  late AnimationController _fabAnimController;

  // ── Color Palette ──────────────────────────────────────────────────
  static const Color _primaryBlue  = Color(0xFF1A3C6E);
  static const Color _accentBlue   = Color(0xFF2E82E8);
  static const Color _bgGray       = Color(0xFFF0F4F9);
  static const Color _textDark     = Color(0xFF1A1F2E);
  static const Color _textMid      = Color(0xFF6B7280);
  static const Color _cardWhite    = Colors.white;
  static const Color _success      = Color(0xFF10B981);
  static const Color _warning      = Color(0xFFF59E0B);
  static const Color _danger       = Color(0xFFEF4444);
  static const Color _purple       = Color(0xFF8B5CF6);
  static const Color _teal         = Color(0xFF06B6D4);

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadDashboardStats();
  }

  @override
  void dispose() {
    _fabAnimController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboardStats() async {
    setState(() => _isLoading = true);
    try {
      final stats = await _databaseService.getDashboardStats();
      if (mounted) setState(() { _stats = stats; _isLoading = false; });
    } catch (e) {
      debugPrint('Error loading stats: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // =====================================================================
  // ROOT BUILD
  // =====================================================================
  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      _buildUsersManagement(),
      // _buildAppointmentsManagement(),
      AdminAppointmentsScreen(
        adminUid: context.read<AuthService>().currentUser?.uid ?? '',
      ),
      _buildFinancialOverview(),
      _buildSettings(),
    ];

    return Scaffold(
      backgroundColor: _bgGray,
      body: pages[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: _cardWhite,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedIndex: _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.group_outlined),
              selectedIcon: Icon(Icons.group_rounded),
              label: 'Users',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.calendar_today_rounded),
              label: 'Appointments',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Financial',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // DASHBOARD TAB
  // =====================================================================
  Widget _buildDashboard() {
    return Scaffold(
      backgroundColor: _bgGray,
      appBar: _buildGradientAppBar(
        title: 'Admin Dashboard',
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: _showNotificationsPanel,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _loadDashboardStats,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) async {
              if (value == 'logout') {
                await context.read<AuthService>().signOut();
              } else if (value == 'profile') {
                _showAdminProfile();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'profile', child: Text('Profile')),
              const PopupMenuItem(value: 'logout', child: Text('Logout')),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(color: _accentBlue),
      )
          : RefreshIndicator(
        onRefresh: _loadDashboardStats,
        color: _accentBlue,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(),
              const SizedBox(height: 16),
              // ★ Pending appointments alert
              StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('appointments')
                    .where('status', isEqualTo: 'pending')
                    .snapshots(),
                builder: (context, snap) {
                  final count = snap.hasData ? snap.data!.docs.length : 0;
                  if (count == 0) return const SizedBox();
                  return GestureDetector(
                    onTap: () => setState(() => _selectedIndex = 2),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.hourglass_top_rounded,
                              color: Colors.orange, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$count appointment${count == 1 ? '' : 's'} awaiting approval',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Color(0xFF92400E)),
                              ),
                              const Text('Tap to review and set times',
                                  style: TextStyle(fontSize: 12, color: Colors.orange)),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded,
                            size: 14, color: Colors.orange),
                      ]),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildRealTimeStats(),
              const SizedBox(height: 16),
              _buildRevenueChart(),
              const SizedBox(height: 16),
              _buildDepartmentOverview(),
              const SizedBox(height: 16),
              _buildTodayAppointmentsSummary(),
              const SizedBox(height: 16),
              _buildRecentActivities(),
              const SizedBox(height: 16),
              _buildQuickActions(),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  AppBar _buildGradientAppBar({
    required String title,
    List<Widget> actions = const [],
    PreferredSizeWidget? bottom,
  }) {
    return AppBar(
      backgroundColor: _primaryBlue,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      actions: actions,
      bottom: bottom,
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_primaryBlue, Color(0xFF2563EB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
    );
  }

  // ── Welcome Card ──────────────────────────────────────────────────
  Widget _buildWelcomeCard() {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('settings').doc('hospital').snapshots(),
      builder: (context, snap) {
        final settings = snap.hasData && snap.data!.exists
            ? snap.data!.data() as Map<String, dynamic>
            : <String, dynamic>{};
        final hospitalName =
            settings['hospitalName'] as String? ?? 'Hospital Management System';

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [_primaryBlue, Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _primaryBlue.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, Admin 👋',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hospitalName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      DateFormat('EEEE, MMMM d, y').format(DateTime.now()),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: _success,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 7, color: Colors.white),
                          SizedBox(width: 5),
                          Text('System Operational',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.admin_panel_settings,
                    size: 40, color: Colors.white),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Real-time Stats from Firebase ────────────────────────────────
  Widget _buildRealTimeStats() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('patients').snapshots(),
      builder: (context, patSnap) {
        final totalPatients = patSnap.hasData ? patSnap.data!.docs.length : 0;

        return StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection('users')
              .where('userType', isEqualTo: 'doctor')
              .snapshots(),
          builder: (context, docSnap) {
            final totalDoctors = docSnap.hasData ? docSnap.data!.docs.length : 0;

            return StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('appointments')
                  .where('appointmentDate',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(
                      DateTime(DateTime.now().year, DateTime.now().month,
                          DateTime.now().day)))
                  .where('appointmentDate',
                  isLessThan: Timestamp.fromDate(
                      DateTime(DateTime.now().year, DateTime.now().month,
                          DateTime.now().day + 1)))
                  .snapshots(),
              builder: (context, apptSnap) {
                final todayAppts =
                apptSnap.hasData ? apptSnap.data!.docs.length : 0;

                return StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('appointments')
                      .where('status', isEqualTo: 'pending')
                      .snapshots(),
                  builder: (context, pendingSnap) {
                    final pendingAppts =
                    pendingSnap.hasData ? pendingSnap.data!.docs.length : 0;

                    return GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.55,
                      children: [
                        _buildStatGridCard('Total Patients',
                            '$totalPatients', Icons.people_alt_rounded,
                            _accentBlue, 'Registered'),
                        _buildStatGridCard('Total Doctors',
                            '$totalDoctors', Icons.medical_services_rounded,
                            _success, 'Active'),
                        _buildStatGridCard("Today's Appts",
                            '$todayAppts', Icons.event_note_rounded,
                            _warning, 'Scheduled'),
                        _buildStatGridCard('Pending Appts',
                            '$pendingAppts', Icons.hourglass_top_rounded,
                            Colors.orange, 'Review!'),
                      ],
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

  Widget _buildStatGridCard(String title, String value, IconData icon,
      Color color, String badge) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.12), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.4),
              blurRadius: 4,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(badge,
                    style: TextStyle(
                        fontSize: 9,
                        color: color,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                  letterSpacing: -0.5)),
          Text(title,
              style: const TextStyle(fontSize: 11, color: _textMid)),
        ],
      ),
    );
  }


  // ── Revenue Chart ────────────────────────────────────────────────
  Widget _buildRevenueChart() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Revenue Overview',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textDark)),
              DropdownButton<String>(
                value: _selectedPeriod,
                isDense: true,
                underline: const SizedBox(),
                items: ['This Week', 'This Month', 'This Year']
                    .map((p) => DropdownMenuItem(
                    value: p,
                    child: Text(p,
                        style: const TextStyle(fontSize: 13))))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedPeriod = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('bills')
                .where('paymentStatus', isEqualTo: 'paid')
                .snapshots(),
            builder: (context, snapshot) {
              final Map<int, double> weeklyData = {
                0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0
              };
              double totalRevenue = 0;

              if (snapshot.hasData) {
                final now = DateTime.now();
                for (final doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final amount =
                  (data['totalAmount'] ?? data['amount'] ?? 0).toDouble();
                  totalRevenue += amount;

                  DateTime? billDate;
                  if (data['paymentDate'] is Timestamp) {
                    billDate = (data['paymentDate'] as Timestamp).toDate();
                  } else if (data['billDate'] is Timestamp) {
                    billDate = (data['billDate'] as Timestamp).toDate();
                  }

                  if (billDate != null) {
                    final diff = now.difference(billDate).inDays;
                    if (diff >= 0 && diff < 7) {
                      final dayIndex = 6 - diff;
                      weeklyData[dayIndex] =
                          (weeklyData[dayIndex] ?? 0) + amount;
                    }
                  }
                }
              }

              final maxY = weeklyData.values.isEmpty
                  ? 5000.0
                  : (weeklyData.values.reduce((a, b) => a > b ? a : b) * 1.3)
                  .clamp(1000.0, double.infinity);

              final avgDaily = totalRevenue / 7;

              return Column(
                children: [
                  SizedBox(
                    height: 180,
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) => FlLine(
                              color: Colors.grey[200]!, strokeWidth: 1),
                        ),
                        titlesData: FlTitlesData(
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              getTitlesWidget: (val, _) {
                                const days = [
                                  'Mon', 'Tue', 'Wed', 'Thu',
                                  'Fri', 'Sat', 'Sun'
                                ];
                                final i = val.toInt();
                                if (i < 0 || i >= days.length) {
                                  return const Text('');
                                }
                                return Text(days[i],
                                    style: const TextStyle(
                                        fontSize: 10, color: _textMid));
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 44,
                              getTitlesWidget: (val, _) => Text(
                                '৳${(val / 1000).toStringAsFixed(0)}k',
                                style: const TextStyle(
                                    fontSize: 9, color: _textMid),
                              ),
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        minX: 0, maxX: 6, minY: 0, maxY: maxY,
                        lineBarsData: [
                          LineChartBarData(
                            spots: weeklyData.entries
                                .map((e) =>
                                FlSpot(e.key.toDouble(), e.value))
                                .toList(),
                            isCurved: true,
                            color: _accentBlue,
                            barWidth: 2.5,
                            isStrokeCapRound: true,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (_, __, ___, ____) =>
                                  FlDotCirclePainter(
                                    radius: 3,
                                    color: _accentBlue,
                                    strokeWidth: 2,
                                    strokeColor: Colors.white,
                                  ),
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [
                                  _accentBlue.withValues(alpha: 0.15),
                                  _accentBlue.withValues(alpha: 0.0),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildChartLegend('Total Revenue',
                          '৳${_formatNumber(totalRevenue.toInt())}', _success),
                      _buildChartLegend('Avg. Daily',
                          '৳${_formatNumber(avgDaily.toInt())}', _accentBlue),
                      _buildChartLegend('Growth', '+18%', _warning),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChartLegend(String label, String value, Color color) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: _textMid)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color)),
      ],
    );
  }

  // ── Department Overview ──────────────────────────────────────────
  Widget _buildDepartmentOverview() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Department Overview',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark)),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('patients').snapshots(),
            builder: (context, snapshot) {
              final Map<String, int> deptCount = {};

              if (snapshot.hasData) {
                for (final doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final dept = data['department'] as String? ?? 'General';
                  if (dept.isNotEmpty) {
                    deptCount[dept] = (deptCount[dept] ?? 0) + 1;
                  }
                }
              }

              if (deptCount.isEmpty) {
                deptCount.addAll({
                  'Cardiology': 0,
                  'Neurology': 0,
                  'Orthopedics': 0,
                  'Pediatrics': 0,
                });
              }

              final total =
              deptCount.values.fold(0, (a, b) => a + b);
              final colors = [
                _danger, _purple, _accentBlue, _success,
                _warning, _teal
              ];
              final names = deptCount.keys.toList();
              final counts = deptCount.values.toList();

              return Column(
                children: [
                  SizedBox(
                    height: 180,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                        sections: List.generate(names.length, (i) {
                          final pct = total > 0
                              ? (counts[i] / total * 100)
                              : (100.0 / names.length);
                          return PieChartSectionData(
                            color: colors[i % colors.length],
                            value: counts[i] > 0
                                ? counts[i].toDouble()
                                : 1,
                            title: '${pct.toStringAsFixed(0)}%',
                            radius: 50,
                            titleStyle: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.white),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(names.length, (i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 10, height: 10,
                          decoration: BoxDecoration(
                            color: colors[i % colors.length],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(names[i],
                              style: const TextStyle(
                                  fontSize: 13, color: _textDark)),
                        ),
                        Text('${counts[i]} patients',
                            style: const TextStyle(
                                fontSize: 12, color: _textMid)),
                      ],
                    ),
                  )),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Today's Appointments Summary ────────────────────────────────
  Widget _buildTodayAppointmentsSummary() {
    final now = DateTime.now();
    final startOfDay = Timestamp.fromDate(
        DateTime(now.year, now.month, now.day));
    final endOfDay = Timestamp.fromDate(
        DateTime(now.year, now.month, now.day, 23, 59, 59));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Today's Appointments",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textDark)),
              TextButton.icon(
                onPressed: () => setState(() => _selectedIndex = 2),
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('appointments')
                .where('appointmentDate',
                isGreaterThanOrEqualTo: startOfDay)
                .where('appointmentDate', isLessThanOrEqualTo: endOfDay)
                .orderBy('appointmentDate')
                .limit(5)
                .snapshots(),
            builder: (context, snap) {
              if (!snap.hasData || snap.data!.docs.isEmpty) {
                return _buildEmptyMini('No appointments today');
              }
              return Column(
                children: snap.data!.docs.map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  final status = (d['status'] as String?) ?? 'scheduled';
                  final statusColor = _getAppointmentStatusColor(status);
                  final patientName = (d['patientName'] as String?) ?? 'Unknown';  // ← null safe
                  final doctorName  = (d['doctorName']  as String?) ?? 'Unknown';  // ← null safe
                  final timeSlot    = (d['timeSlot']    as String?) ?? '';

                  DateTime? apptDate;
                  if (d['appointmentDate'] is Timestamp) {
                    apptDate = (d['appointmentDate'] as Timestamp).toDate();
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _bgGray,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: statusColor.withValues(alpha: 0.15),
                          child: Text(
                            patientName.isNotEmpty ? patientName[0].toUpperCase() : '?',
                            style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                patientName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: _textDark),
                              ),
                              Text(
                                'Dr. $doctorName',
                                style: const TextStyle(fontSize: 11, color: _textMid),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              timeSlot.isNotEmpty
                                  ? timeSlot
                                  : (apptDate != null
                                  ? DateFormat('HH:mm').format(apptDate)
                                  : '—'),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  color: _textDark),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Recent Activities ────────────────────────────────────────────
  Widget _buildRecentActivities() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Activities',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textDark)),
              TextButton(onPressed: () {}, child: const Text('View All')),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('appointments')
                .orderBy('createdAt', descending: true)
                .limit(4)
                .snapshots(),
            builder: (context, apptSnap) {
              return StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('bills')
                    .orderBy('createdAt', descending: true)
                    .limit(3)
                    .snapshots(),
                builder: (context, billSnap) {
                  final List<Map<String, dynamic>> activities = [];

                  if (apptSnap.hasData) {
                    for (final doc in apptSnap.data!.docs) {
                      final d = doc.data() as Map<String, dynamic>;
                      DateTime? ts;
                      if (d['createdAt'] is Timestamp) {
                        ts = (d['createdAt'] as Timestamp).toDate();
                      }
                      activities.add({
                        'type': 'appointment',
                        'title': 'Appointment scheduled',
                        'subtitle':
                        '${d['patientName'] ?? 'Patient'} → Dr. ${d['doctorName'] ?? ''}',
                        'time': ts,
                        'icon': Icons.calendar_today_rounded,
                        'color': _accentBlue,
                      });
                    }
                  }

                  if (billSnap.hasData) {
                    for (final doc in billSnap.data!.docs) {
                      final d = doc.data() as Map<String, dynamic>;
                      DateTime? ts;
                      if (d['createdAt'] is Timestamp) {
                        ts = (d['createdAt'] as Timestamp).toDate();
                      }
                      activities.add({
                        'type': 'payment',
                        'title': 'Bill generated',
                        'subtitle':
                        '৳${d['totalAmount'] ?? d['amount'] ?? 0} • ${d['patientName'] ?? 'Patient'}',
                        'time': ts,
                        'icon': Icons.receipt_rounded,
                        'color': _warning,
                      });
                    }
                  }

                  activities.sort((a, b) {
                    final tA = a['time'] as DateTime?;
                    final tB = b['time'] as DateTime?;
                    if (tA == null && tB == null) return 0;
                    if (tA == null) return 1;
                    if (tB == null) return -1;
                    return tB.compareTo(tA);
                  });

                  final display = activities.take(6).toList();

                  if (display.isEmpty) {
                    return _buildEmptyMini('No recent activities');
                  }

                  return Column(
                    children: display.map((activity) {
                      final time = activity['time'] as DateTime?;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: (activity['color'] as Color)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                activity['icon'] as IconData,
                                color: activity['color'] as Color,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(activity['title'] as String,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: _textDark)),
                                  Text(activity['subtitle'] as String,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: _textMid),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                            Text(
                              time != null ? _timeAgo(time) : '',
                              style: const TextStyle(
                                  fontSize: 10, color: _textMid),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Quick Actions ────────────────────────────────────────────────
  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quick Actions',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark)),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.0,
            children: [
              _buildActionButton('Add Patient', Icons.person_add_rounded,
                  _accentBlue, () => _showAddPatientDialog()),
              _buildActionButton('Add Doctor', Icons.medical_services_rounded,
                  _success, () => _showAddDoctorDialog()),
              _buildActionButton('Add Staff', Icons.badge_rounded,
                  _purple, () => _showAddStaffDialog()),
              _buildActionButton('New Bill', Icons.receipt_long_rounded,
                  _warning, () => _showCreateBillDialog()),
              _buildActionButton('Reports', Icons.bar_chart_rounded,
                  _teal, () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const ReportsScreen()))),
              _buildActionButton('Backup', Icons.backup_rounded,
                  _danger, _showBackupDialog),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w600),
                maxLines: 2),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // USERS MANAGEMENT TAB
  // =====================================================================
  Widget _buildUsersManagement() {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _bgGray,
        appBar: _buildGradientAppBar(
          title: 'User Management',
          actions: [
            IconButton(
              icon: const Icon(Icons.search_rounded, color: Colors.white),
              onPressed: _showSearchDialog,
            ),
            IconButton(
              icon: const Icon(Icons.person_add_rounded, color: Colors.white),
              onPressed: _showAddUserOptions,
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Patients'),
              Tab(text: 'Doctors'),
              Tab(text: 'Staff'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildPatientsList(),
            _buildDoctorsList(),
            _buildStaffList(),
          ],
        ),
      ),
    );
  }

  // ── Patients List ────────────────────────────────────────────────
  Widget _buildPatientsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('patients').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: _accentBlue));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState('No patients found', Icons.people_outline);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (_, i) {
            final doc = snapshot.data!.docs[i];
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            try {
              final patient = Patient.fromMap(data);
              return _buildPatientCard(patient);
            } catch (e) {
              return _buildRawPatientCard(data);
            }
          },
        );
      },
    );
  }

  Widget _buildRawPatientCard(Map<String, dynamic> data) {
    final firstName = data['firstName'] as String? ?? '';
    final lastName = data['lastName'] as String? ?? '';
    final fullName = '$firstName $lastName'.trim().isEmpty
        ? (data['name'] as String? ?? 'Unknown Patient')
        : '$firstName $lastName'.trim();
    final phone = data['phone'] as String? ?? '—';
    final email = data['email'] as String? ?? '—';
    final id = data['id'] as String? ?? '';

    return _buildUserCard(
      name: fullName,
      subtitle1: phone,
      subtitle2: email,
      id: id,
      color: _accentBlue,
      onView: () => _showRawDetails(fullName, data),
      onEdit: () => _showEditRawDialog(id, data),
      onDelete: () => _confirmDelete('patient', id, 'patients'),
    );
  }

  Widget _buildPatientCard(Patient patient) {
    return _buildUserCard(
      name: patient.fullName.isEmpty ? 'Unknown Patient' : patient.fullName,
      subtitle1: patient.phone.isEmpty ? '—' : patient.phone,
      subtitle2: patient.email.isEmpty ? '—' : patient.email,
      id: patient.id,
      color: _accentBlue,
      onView: () => _showPatientDetails(patient),
      onEdit: () => _showEditPatientDialog(patient),
      onDelete: () => _confirmDelete('patient', patient.id, 'patients'),
    );
  }

  // ── Doctors List ─────────────────────────────────────────────────
  Widget _buildDoctorsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('users')
          .where('userType', isEqualTo: 'doctor')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: _accentBlue));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
              'No doctors found', Icons.medical_services_outlined);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (_, i) {
            final doc = snapshot.data!.docs[i];
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;

            final firstName = data['firstName'] as String? ?? '';
            final lastName = data['lastName'] as String? ?? '';
            final fullName = '$firstName $lastName'.trim().isEmpty
                ? (data['name'] as String? ?? 'Unknown Doctor')
                : '$firstName $lastName'.trim();
            final spec = data['specialization'] as String? ?? 'General';
            final status = data['status'] as String? ?? 'available';
            final statusColor = _getStatusColor(status);

            try {
              final doctor = Doctor.fromMap(data);
              return _buildUserCard(
                name: 'Dr. ${doctor.fullName.isEmpty ? 'Unknown' : doctor.fullName}',
                subtitle1: doctor.specialization,
                subtitle2: 'License: ${doctor.licenseNumber}',
                id: doctor.id,
                color: statusColor,
                badge: status,
                badgeColor: statusColor,
                onView: () => _showDoctorDetails(doctor),
                onEdit: () => _showEditDoctorDialog(doctor),
                onDelete: () => _confirmDisable('doctor', doctor.id),
                deleteLabel: 'Disable',
                deleteIcon: Icons.block_rounded,
                deleteColor: Colors.orange,
              );
            } catch (_) {
              return _buildUserCard(
                name: 'Dr. $fullName',
                subtitle1: spec,
                subtitle2: 'Status: $status',
                id: doc.id,
                color: statusColor,
                badge: status,
                badgeColor: statusColor,
                onView: () => _showRawDetails('Dr. $fullName', data),
                onEdit: () => _showEditRawDialog(doc.id, data),
                onDelete: () => _confirmDisable('doctor', doc.id),
                deleteLabel: 'Disable',
                deleteIcon: Icons.block_rounded,
                deleteColor: Colors.orange,
              );
            }
          },
        );
      },
    );
  }

  // ── Staff List ───────────────────────────────────────────────────
  Widget _buildStaffList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('users')
          .where('userType', isEqualTo: 'staff')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: _accentBlue));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
              'No staff members found', Icons.badge_outlined);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (_, i) {
            final doc = snapshot.data!.docs[i];
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            final member = StaffMember.fromMap(data);

            return _buildUserCard(
              name: member.name.isEmpty ? 'Unknown Staff' : member.name,
              subtitle1: member.role.isEmpty ? '—' : member.role,
              subtitle2: member.department.isEmpty ? '—' : member.department,
              id: member.id,
              color: _purple,
              onView: () => _showStaffDetails(member),
              onEdit: () => _showEditStaffDialog(member),
              onDelete: () => _confirmDeleteStaff(member.id),
            );
          },
        );
      },
    );
  }

  // ── Generic User Card ────────────────────────────────────────────
  Widget _buildUserCard({
    required String name,
    required String subtitle1,
    required String subtitle2,
    required String id,
    required Color color,
    String? badge,
    Color? badgeColor,
    required VoidCallback onView,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
    String deleteLabel = 'Delete',
    IconData deleteIcon = Icons.delete_rounded,
    Color deleteColor = Colors.red,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: ListTile(
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 15),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: _textDark),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: (badgeColor ?? color).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(badge,
                    style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: badgeColor ?? color)),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.phone_rounded, size: 11, color: _textMid),
                const SizedBox(width: 4),
                Text(subtitle1,
                    style: const TextStyle(fontSize: 11, color: _textMid)),
              ],
            ),
            Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    size: 11, color: _textMid),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(subtitle2,
                      style: const TextStyle(
                          fontSize: 11, color: _textMid),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (val) {
            if (val == 'view') onView();
            if (val == 'edit') onEdit();
            if (val == 'delete') onDelete();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'view',
              child: Row(children: [
                Icon(Icons.visibility_rounded, size: 18),
                SizedBox(width: 8),
                Text('View Details'),
              ]),
            ),
            const PopupMenuItem(
              value: 'edit',
              child: Row(children: [
                Icon(Icons.edit_rounded, size: 18),
                SizedBox(width: 8),
                Text('Edit'),
              ]),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(children: [
                Icon(deleteIcon, size: 18, color: deleteColor),
                const SizedBox(width: 8),
                Text(deleteLabel,
                    style: TextStyle(color: deleteColor)),
              ]),
            ),
          ],
        ),
      ),
    );
  }


  // =====================================================================
  // FINANCIAL OVERVIEW TAB
  // =====================================================================
  Widget _buildFinancialOverview() {
    return Scaffold(
      backgroundColor: _bgGray,
      appBar: _buildGradientAppBar(
        title: 'Financial Overview',
        actions: [
          IconButton(
              icon: const Icon(Icons.download_rounded, color: Colors.white),
              onPressed: () {}),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('bills').snapshots(),
        builder: (context, snapshot) {
          double totalRevenue = 0;
          double pendingAmount = 0;
          double todayCollection = 0;
          int transactionCount = 0;

          if (snapshot.hasData) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            for (final doc in snapshot.data!.docs) {
              final d = doc.data() as Map<String, dynamic>;
              final amount =
              (d['totalAmount'] ?? d['amount'] ?? 0).toDouble();
              final status =
                  d['paymentStatus'] as String? ?? 'pending';
              if (status == 'paid') {
                totalRevenue += amount;
                transactionCount++;
                DateTime? pd;
                if (d['paymentDate'] is Timestamp) {
                  pd = (d['paymentDate'] as Timestamp).toDate();
                } else if (d['billDate'] is Timestamp) {
                  pd = (d['billDate'] as Timestamp).toDate();
                }
                if (pd != null) {
                  final pDay = DateTime(pd.year, pd.month, pd.day);
                  if (!pDay.isBefore(today) && !pDay.isAfter(today)) {
                    todayCollection += amount;
                  }
                }
              } else {
                pendingAmount += amount;
              }
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Financial Cards
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    _buildFinancialCard('Total Revenue',
                        '৳${_formatNumber(totalRevenue.toInt())}',
                        Icons.attach_money_rounded, _success, '+15%'),
                    _buildFinancialCard('Pending',
                        '৳${_formatNumber(pendingAmount.toInt())}',
                        Icons.pending_rounded, _warning,
                        '${_stats['pendingBills'] ?? 0} bills'),
                    _buildFinancialCard("Today's",
                        '৳${_formatNumber(todayCollection.toInt())}',
                        Icons.today_rounded, _accentBlue,
                        '$transactionCount txns'),
                    _buildFinancialCard('Monthly Avg',
                        '৳${_formatNumber((totalRevenue / 12).toInt())}',
                        Icons.analytics_rounded, _purple, '+8%'),
                  ],
                ),
                const SizedBox(height: 16),

                // Payment method breakdown
                _buildPaymentMethodChart(),

                const SizedBox(height: 16),

                // Recent Transactions
                const Text('Recent Transactions',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _textDark)),
                const SizedBox(height: 12),

                StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('bills')
                      .where('paymentStatus', isEqualTo: 'paid')
                      .orderBy('paymentDate', descending: true)
                      .limit(10)
                      .snapshots(),
                  builder: (context, txSnap) {
                    if (!txSnap.hasData ||
                        txSnap.data!.docs.isEmpty) {
                      return _buildEmptyMini('No transactions yet');
                    }
                    return Column(
                      children: txSnap.data!.docs.map((doc) {
                        final d = doc.data() as Map<String, dynamic>;
                        final amount =
                        (d['totalAmount'] ?? d['amount'] ?? 0)
                            .toDouble();
                        DateTime? pd;
                        if (d['paymentDate'] is Timestamp) {
                          pd = (d['paymentDate'] as Timestamp).toDate();
                        } else if (d['billDate'] is Timestamp) {
                          pd = (d['billDate'] as Timestamp).toDate();
                        }
                        final patientName =
                            d['patientName'] as String? ?? 'Patient';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _cardWhite,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black
                                      .withValues(alpha: 0.04),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2))
                            ],
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor:
                                _success.withValues(alpha: 0.12),
                                child: Text(
                                  patientName.isNotEmpty
                                      ? patientName[0].toUpperCase()
                                      : 'P',
                                  style: const TextStyle(
                                      color: _success,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(patientName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: _textDark)),
                                    Text(
                                      'Bill #${doc.id.substring(0, min(8, doc.id.length))}${pd != null ? '  •  ${DateFormat('MMM d').format(pd)}' : ''}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: _textMid),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '৳${_formatNumber(amount.toInt())}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: _success),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaymentMethodChart() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('bills')
          .where('paymentStatus', isEqualTo: 'paid')
          .snapshots(),
      builder: (context, snap) {
        final Map<String, double> methods = {};
        if (snap.hasData) {
          for (final doc in snap.data!.docs) {
            final d = doc.data() as Map<String, dynamic>;
            final method =
                d['paymentMethod'] as String? ?? 'Cash';
            final amount =
            (d['totalAmount'] ?? d['amount'] ?? 0).toDouble();
            methods[method] = (methods[method] ?? 0) + amount;
          }
        }

        if (methods.isEmpty) return const SizedBox();

        final total = methods.values.fold(0.0, (a, b) => a + b);
        final colors = [_accentBlue, _success, _warning, _purple, _teal];

        return Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 0),
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Payment Methods',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _textDark)),
              const SizedBox(height: 14),
              ...methods.entries.toList().asMap().entries.map((e) {
                final idx = e.key;
                final entry = e.value;
                final pct = total == 0 ? 0.0 : entry.value / total;
                final color = colors[idx % colors.length];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Text(entry.key,
                              style: const TextStyle(
                                  fontSize: 13, color: _textDark)),
                          Text(
                              '৳${_formatNumber(entry.value.toInt())} (${(pct * 100).toStringAsFixed(0)}%)',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: color,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 7,
                          backgroundColor:
                          Colors.grey.withValues(alpha: 0.1),
                          valueColor:
                          AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFinancialCard(
      String title, String value, IconData icon, Color color, String sub) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardWhite,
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              Text(sub,
                  style:
                  const TextStyle(fontSize: 10, color: _textMid)),
            ],
          ),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: color)),
          Text(title,
              style: const TextStyle(fontSize: 11, color: _textMid)),
        ],
      ),
    );
  }


  // =====================================================================
  // SETTINGS TAB
  // =====================================================================
  Widget _buildSettings() {
    return Scaffold(
      backgroundColor: _bgGray,
      appBar: _buildGradientAppBar(title: 'Settings'),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('settings').doc('hospital').snapshots(),
        builder: (context, settingsSnap) {
          final settings = settingsSnap.hasData && settingsSnap.data!.exists
              ? settingsSnap.data!.data() as Map<String, dynamic>
              : <String, dynamic>{};
          final emailNotif =
              settings['emailNotifications'] as bool? ?? true;

          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              _buildSettingsCard(title: 'System', children: [
                _buildSettingsTile(Icons.business_rounded,
                    'Hospital Information', 'Update hospital details',
                        () => _showHospitalInfoDialog(settings)),
                _buildSettingsDivider(),
                _buildSettingsTile(Icons.access_time_rounded,
                    'Working Hours', 'Set operating hours',
                        () => _showWorkingHoursDialog(settings)),
                _buildSettingsDivider(),
                _buildSettingsTile(Icons.local_hospital_rounded,
                    'Departments', 'Manage departments',
                        () => _showDepartmentsDialog()),
              ]),
              const SizedBox(height: 14),
              _buildSettingsCard(title: 'Security', children: [
                _buildSettingsTile(Icons.security_rounded,
                    'Access Control', 'Manage user permissions', () {}),
                _buildSettingsDivider(),
                _buildSettingsTile(Icons.backup_rounded,
                    'Backup & Restore', 'Manage data backups',
                    _showBackupDialog),
                _buildSettingsDivider(),
                _buildSettingsTile(Icons.history_rounded,
                    'Audit Logs', 'View system activity',
                        () => _showAuditLogs()),
              ]),
              const SizedBox(height: 14),
              _buildSettingsCard(title: 'Notifications', children: [
                SwitchListTile(
                  secondary: const Icon(Icons.email_outlined,
                      color: _primaryBlue),
                  title: const Text('Email Notifications',
                      style: TextStyle(fontSize: 14, color: _textDark)),
                  subtitle: const Text('Receive system alerts via email',
                      style: TextStyle(fontSize: 12, color: _textMid)),
                  value: emailNotif,
                  activeColor: _primaryBlue,
                  onChanged: (val) {
                    _firestore.collection('settings').doc('hospital').set(
                        {'emailNotifications': val},
                        SetOptions(merge: true));
                  },
                ),
              ]),
              const SizedBox(height: 14),
              _buildSettingsCard(title: 'Database', children: [
                _buildSettingsTile(Icons.cloud_rounded,
                    'Firebase Connection', 'Connected to Firestore',
                        () {},
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('Active',
                          style: TextStyle(
                              fontSize: 11,
                              color: _success,
                              fontWeight: FontWeight.bold)),
                    )),
              ]),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSettingsCard(
      {required String title, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _textDark)),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
      IconData icon, String title, String subtitle, VoidCallback onTap,
      {Widget? trailing}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: _primaryBlue.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: _primaryBlue, size: 20),
      ),
      title:
      Text(title, style: const TextStyle(fontSize: 14, color: _textDark)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: _textMid)),
      trailing: trailing ??
          const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: _textMid),
      onTap: onTap,
    );
  }

  Widget _buildSettingsDivider() =>
      const Divider(height: 1, indent: 56, endIndent: 16);

  // =====================================================================
  // DIALOGS
  // =====================================================================

  // ── Add Patient Dialog (Beautiful) ───────────────────────────────
  void _showAddPatientDialog() {
    final firstNameCtrl = TextEditingController();
    final lastNameCtrl  = TextEditingController();
    final phoneCtrl     = TextEditingController();
    final emailCtrl     = TextEditingController();
    final addressCtrl   = TextEditingController();
    final dobCtrl       = TextEditingController();
    final bloodCtrl     = TextEditingController();
    String selectedGender = 'Male';
    String selectedDept   = 'General';
    final formKey = GlobalKey<FormState>();

    final departments = [
      'General', 'Cardiology', 'Neurology',
      'Orthopedics', 'Pediatrics', 'Oncology', 'Gynecology'
    ];
    final bloodGroups = [
      'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
    ];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setStateDialog) => Dialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.all(16),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        colors: [_primaryBlue, Color(0xFF2563EB)]),
                    borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20)),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Colors.white24,
                        child: Icon(Icons.person_add_rounded,
                            color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      const Text('Add New Patient',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close_rounded,
                            color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                // Form
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionLabel('Personal Information'),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _buildFormField(
                                    firstNameCtrl, 'First Name',
                                    Icons.person_rounded,
                                    required: true),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildFormField(
                                    lastNameCtrl, 'Last Name',
                                    Icons.person_outline_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: selectedGender,
                                  decoration: _inputDeco(
                                      'Gender', Icons.wc_rounded),
                                  items: ['Male', 'Female', 'Other']
                                      .map((g) => DropdownMenuItem(
                                      value: g, child: Text(g)))
                                      .toList(),
                                  onChanged: (v) => setStateDialog(
                                          () => selectedGender = v!),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: selectedDept,
                                  decoration: _inputDeco('Department',
                                      Icons.local_hospital_rounded),
                                  items: departments
                                      .map((d) => DropdownMenuItem(
                                      value: d, child: Text(d)))
                                      .toList(),
                                  onChanged: (v) => setStateDialog(
                                          () => selectedDept = v!),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _sectionLabel('Contact Details'),
                          const SizedBox(height: 10),
                          _buildFormField(phoneCtrl, 'Phone Number',
                              Icons.phone_rounded,
                              required: true,
                              keyboardType: TextInputType.phone),
                          const SizedBox(height: 10),
                          _buildFormField(emailCtrl, 'Email Address',
                              Icons.email_rounded,
                              keyboardType: TextInputType.emailAddress),
                          const SizedBox(height: 10),
                          _buildFormField(
                              addressCtrl, 'Address', Icons.location_on_rounded,
                              maxLines: 2),
                          const SizedBox(height: 16),
                          _sectionLabel('Medical Information'),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _buildFormField(
                                    dobCtrl, 'Date of Birth',
                                    Icons.cake_rounded,
                                    hint: 'YYYY-MM-DD'),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  decoration: _inputDeco('Blood Group',
                                      Icons.bloodtype_rounded),
                                  items: bloodGroups
                                      .map((b) => DropdownMenuItem(
                                      value: b, child: Text(b)))
                                      .toList(),
                                  onChanged: (v) {
                                    bloodCtrl.text = v ?? '';
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                vertical: 13),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;
                            Navigator.pop(context);

                            await _firestore.collection('patients').add({
                              'firstName': firstNameCtrl.text.trim(),
                              'lastName': lastNameCtrl.text.trim(),
                              'phone': phoneCtrl.text.trim(),
                              'email': emailCtrl.text.trim(),
                              'address': addressCtrl.text.trim(),
                              'gender': selectedGender,
                              'department': selectedDept,
                              'bloodGroup': bloodCtrl.text,
                              'dateOfBirth': dobCtrl.text.trim(),
                              'userType': 'patient',
                              'allergies': [],
                              'chronicConditions': [],
                              'registrationDate':
                              FieldValue.serverTimestamp(),
                              'createdAt': FieldValue.serverTimestamp(),
                            });
                            _showSnack(
                                '✅ Patient added successfully');
                          },
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Add Patient'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                vertical: 13),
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
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: _primaryBlue,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: _textDark)),
      ],
    );
  }

  Widget _buildFormField(TextEditingController ctrl, String label, IconData icon,
      {bool required = false,
        TextInputType keyboardType = TextInputType.text,
        int maxLines = 1,
        String? hint}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: _inputDeco(label, icon, hint: hint),
      validator: required
          ? (v) => v == null || v.isEmpty ? '$label is required' : null
          : null,
    );
  }

  InputDecoration _inputDeco(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 12, color: _primaryBlue),
      filled: true,
      fillColor: _bgGray,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _accentBlue, width: 1.5),
      ),
    );
  }

  // ── Add Doctor Dialog ─────────────────────────────────────────────
  void _showAddDoctorDialog() {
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
    final nameCtrl  = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final licCtrl   = TextEditingController();
    final feeCtrl   = TextEditingController();
    final expCtrl   = TextEditingController();
    final formKey   = GlobalKey<FormState>();

    // ড্রপডাউনের সিলেক্টেড ভ্যালু ট্র্যাক করার জন্য ভ্যারিয়েবল
    String? selectedSpec;

    showDialog(
      context: context,
      builder: (_) {

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              insetPadding: const EdgeInsets.all(16),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            colors: [Color(0xFF059669), Color(0xFF10B981)]),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Colors.white24,
                            child: Icon(Icons.medical_services_rounded, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          const Text('Add New Doctor',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),

                    // === ডায়ালগ বডি / ফর্ম ===
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: formKey,
                          child: Column(
                            children: [
                              _buildFormField(nameCtrl, 'Full Name', Icons.person_rounded, required: true),
                              const SizedBox(height: 10),

                              // ★ টেক্সট ফিল্ডের বদলে স্পেশালাইজেশন ড্রপডাউন ★
                              DropdownButtonFormField<String>(
                                value: selectedSpec,
                                hint: const Text('Select Specialization'),
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.medical_services_rounded, color: Colors.grey),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                ),
                                items: _specs.map((spec) {
                                  return DropdownMenuItem<String>(
                                    value: spec['label'] as String,
                                    child: Row(
                                      children: [
                                        Icon(spec['icon'] as IconData, color: const Color(0xFF10B981), size: 20),
                                        const SizedBox(width: 10),
                                        Text(spec['label'] as String),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                validator: (value) => value == null ? 'Specialization is required' : null,
                                onChanged: (newValue) {
                                  // ডায়ালগের ভেতরের স্টেট আপডেট করার জন্য setDialogState ব্যবহার করা হয়েছে
                                  setDialogState(() {
                                    selectedSpec = newValue;
                                  });
                                },
                              ),

                              const SizedBox(height: 10),
                              _buildFormField(licCtrl, 'License Number', Icons.badge_rounded, required: true),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildFormField(phoneCtrl, 'Phone', Icons.phone_rounded, keyboardType: TextInputType.phone),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildFormField(expCtrl, 'Experience (yrs)', Icons.work_rounded, keyboardType: TextInputType.number),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildFormField(emailCtrl, 'Email', Icons.email_rounded, keyboardType: TextInputType.emailAddress),
                              const SizedBox(height: 10),
                              _buildFormField(feeCtrl, 'Consultation Fee (৳)', Icons.monetization_on_rounded, keyboardType: TextInputType.number),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                if (!formKey.currentState!.validate()) return;
                                Navigator.pop(context);

                                final parts = nameCtrl.text.trim().split(' ');
                                await _firestore.collection('users').add({
                                  'firstName': parts.first,
                                  'lastName': parts.length > 1 ? parts.sublist(1).join(' ') : '',
                                  'specialization': selectedSpec, // ★ এখানে ড্রপডাউন থেকে সিলেক্টেড ভ্যালু বসবে ★
                                  'licenseNumber': licCtrl.text.trim(),
                                  'phone': phoneCtrl.text.trim(),
                                  'email': emailCtrl.text.trim(),
                                  'consultationFee': double.tryParse(feeCtrl.text) ?? 0.0,
                                  'experienceYears': int.tryParse(expCtrl.text) ?? 0,
                                  'userType': 'doctor',
                                  'status': 'available',
                                  'qualification': '',
                                  'availableDays': [
                                    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'
                                  ],
                                  'startTime': '09:00',
                                  'endTime': '17:00',
                                  'createdAt': FieldValue.serverTimestamp(),
                                });
                                _showSnack('✅ Doctor added successfully');
                              },
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: const Text('Add Doctor'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _success,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
        );
      },
    );
  }
  // ── Add Staff Dialog ──────────────────────────────────────────────
  void _showAddStaffDialog() {
    final nameCtrl  = TextEditingController();
    final roleCtrl  = TextEditingController();
    final deptCtrl  = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final formKey   = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _purple.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.badge_rounded, color: _purple),
            ),
            const SizedBox(width: 10),
            const Text('Add Staff'),
          ],
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildFormField(nameCtrl, 'Full Name', Icons.person_rounded,
                    required: true),
                const SizedBox(height: 10),
                _buildFormField(roleCtrl, 'Role (e.g. Nurse)',
                    Icons.work_rounded, required: true),
                const SizedBox(height: 10),
                _buildFormField(deptCtrl, 'Department',
                    Icons.local_hospital_rounded, required: true),
                const SizedBox(height: 10),
                _buildFormField(phoneCtrl, 'Phone', Icons.phone_rounded,
                    keyboardType: TextInputType.phone),
                const SizedBox(height: 10),
                _buildFormField(emailCtrl, 'Email', Icons.email_rounded,
                    keyboardType: TextInputType.emailAddress),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context);
              await _firestore.collection('users').add({
                'name': nameCtrl.text.trim(),
                'role': roleCtrl.text.trim(),
                'department': deptCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'email': emailCtrl.text.trim(),
                'userType': 'staff',
                'status': 'active',
                'joinDate': FieldValue.serverTimestamp(),
                'createdAt': FieldValue.serverTimestamp(),
              });
              _showSnack('✅ Staff member added');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _purple, foregroundColor: Colors.white),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // ── Create Bill Dialog ────────────────────────────────────────────
  void _showCreateBillDialog() {
    final patientCtrl = TextEditingController();
    final patientIdCtrl = TextEditingController();
    final consultFeeCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String selectedPaymentStatus = 'pending';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setStateDlg) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.receipt_long_rounded,
                    color: _warning),
              ),
              const SizedBox(width: 10),
              const Text('Create Bill'),
            ],
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildFormField(patientCtrl, 'Patient Name',
                      Icons.person_rounded, required: true),
                  const SizedBox(height: 10),
                  _buildFormField(patientIdCtrl, 'Patient ID (optional)',
                      Icons.badge_rounded),
                  const SizedBox(height: 10),
                  _buildFormField(consultFeeCtrl, 'Consultation Fee (৳)',
                      Icons.monetization_on_rounded,
                      required: true,
                      keyboardType: TextInputType.number),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedPaymentStatus,
                    decoration: _inputDeco(
                        'Payment Status', Icons.payment_rounded),
                    items: ['pending', 'paid']
                        .map((s) => DropdownMenuItem(
                        value: s, child: Text(s.toUpperCase())))
                        .toList(),
                    onChanged: (v) =>
                        setStateDlg(() => selectedPaymentStatus = v!),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(context);
                final fee = double.tryParse(consultFeeCtrl.text) ?? 0.0;
                await _firestore.collection('bills').add({
                  'patientName': patientCtrl.text.trim(),
                  'patientId': patientIdCtrl.text.trim(),
                  'consultationFee': fee,
                  'subtotal': fee,
                  'tax': 0.0,
                  'discount': 0.0,
                  'totalAmount': fee,
                  'items': [],
                  'paymentStatus': selectedPaymentStatus,
                  'paymentMethod': '',
                  'billDate': FieldValue.serverTimestamp(),
                  'createdAt': FieldValue.serverTimestamp(),
                });
                _showSnack('✅ Bill created successfully');
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: _warning, foregroundColor: Colors.white),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }


  void _showAssignBedDialog(String bedId) {
    final patientNameCtrl = TextEditingController();
    final patientIdCtrl   = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Assign Patient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFormField(patientNameCtrl, 'Patient Name',
                Icons.person_rounded),
            const SizedBox(height: 10),
            _buildFormField(patientIdCtrl, 'Patient ID', Icons.badge_rounded),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore.collection('beds').doc(bedId).update({
                'status': 'occupied',
                'patientName': patientNameCtrl.text.trim(),
                'patientId': patientIdCtrl.text.trim(),
              });
              _showSnack('Patient assigned to bed');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Assign'),
          ),
        ],
      ),
    );
  }

  // ── Edit Patient ──────────────────────────────────────────────────
  void _showEditPatientDialog(Patient patient) {
    final phoneCtrl   = TextEditingController(text: patient.phone);
    final addressCtrl = TextEditingController(text: patient.address);
    final emailCtrl   = TextEditingController(text: patient.email);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit ${patient.fullName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildFormField(phoneCtrl, 'Phone', Icons.phone_rounded),
              const SizedBox(height: 10),
              _buildFormField(emailCtrl, 'Email', Icons.email_rounded),
              const SizedBox(height: 10),
              _buildFormField(
                  addressCtrl, 'Address', Icons.location_on_rounded,
                  maxLines: 2),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore
                  .collection('patients')
                  .doc(patient.id)
                  .update({
                'phone': phoneCtrl.text.trim(),
                'email': emailCtrl.text.trim(),
                'address': addressCtrl.text.trim(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
              _showSnack('Patient updated');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditRawDialog(String id, Map<String, dynamic> data) {
    final collection =
    data['userType'] == 'patient' ? 'patients' : 'users';
    final phoneCtrl =
    TextEditingController(text: data['phone'] as String? ?? '');
    final emailCtrl =
    TextEditingController(text: data['email'] as String? ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Record'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFormField(phoneCtrl, 'Phone', Icons.phone_rounded),
            const SizedBox(height: 10),
            _buildFormField(emailCtrl, 'Email', Icons.email_rounded),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore.collection(collection).doc(id).update({
                'phone': phoneCtrl.text.trim(),
                'email': emailCtrl.text.trim(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
              _showSnack('Record updated');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Edit Doctor ───────────────────────────────────────────────────
  void _showEditDoctorDialog(Doctor doctor) {
    final specCtrl =
    TextEditingController(text: doctor.specialization);
    final feeCtrl  =
    TextEditingController(text: doctor.consultationFee.toString());

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit Dr. ${doctor.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFormField(specCtrl, 'Specialization',
                Icons.medical_services_rounded),
            const SizedBox(height: 10),
            _buildFormField(feeCtrl, 'Consultation Fee (৳)',
                Icons.monetization_on_rounded,
                keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore.collection('users').doc(doctor.id).update({
                'specialization': specCtrl.text.trim(),
                'consultationFee':
                double.tryParse(feeCtrl.text) ?? 0.0,
                'updatedAt': FieldValue.serverTimestamp(),
              });
              _showSnack('Doctor updated');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Edit Staff ────────────────────────────────────────────────────
  void _showEditStaffDialog(StaffMember member) {
    final roleCtrl = TextEditingController(text: member.role);
    final deptCtrl = TextEditingController(text: member.department);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit ${member.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFormField(roleCtrl, 'Role', Icons.work_rounded),
            const SizedBox(height: 10),
            _buildFormField(
                deptCtrl, 'Department', Icons.local_hospital_rounded),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore
                  .collection('users')
                  .doc(member.id)
                  .update({
                'role': roleCtrl.text.trim(),
                'department': deptCtrl.text.trim(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
              _showSnack('Staff updated');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Details Dialogs ───────────────────────────────────────────────
  void _showRawDetails(String name, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(name),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: data.entries
                .where((e) =>
            e.key != 'id' &&
                e.value != null &&
                e.value.toString().isNotEmpty)
                .map((e) => _buildDetailRow(e.key, '${e.value}'))
                .toList(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  void _showPatientDetails(Patient patient) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: _accentBlue.withValues(alpha: 0.12),
              child: Text(patient.fullName.isNotEmpty
                  ? patient.fullName[0].toUpperCase()
                  : '?',
                  style: const TextStyle(color: _accentBlue)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(patient.fullName.isEmpty
                ? 'Unknown Patient'
                : patient.fullName)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Phone', patient.phone.isEmpty ? '—' : patient.phone),
              _buildDetailRow('Email', patient.email.isEmpty ? '—' : patient.email),
              _buildDetailRow('Blood Group', patient.bloodGroup),
              _buildDetailRow('Age', '${patient.age} years'),
              _buildDetailRow('Address', patient.address.isEmpty ? '—' : patient.address),
              if (patient.allergies.isNotEmpty)
                _buildDetailRow('Allergies', patient.allergies.join(', ')),
              if (patient.chronicConditions.isNotEmpty)
                _buildDetailRow('Conditions', patient.chronicConditions.join(', ')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  void _showDoctorDetails(Doctor doctor) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: _success.withValues(alpha: 0.12),
              child: Text(doctor.fullName.isNotEmpty
                  ? doctor.fullName[0].toUpperCase()
                  : 'D',
                  style: const TextStyle(color: _success)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('Dr. ${doctor.fullName.isEmpty ? 'Unknown' : doctor.fullName}')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Specialization', doctor.specialization),
              _buildDetailRow('License', doctor.licenseNumber),
              _buildDetailRow('Experience', '${doctor.experienceYears} years'),
              _buildDetailRow('Fee', '৳${doctor.consultationFee}'),
              _buildDetailRow('Phone', doctor.phone.isEmpty ? '—' : doctor.phone),
              _buildDetailRow('Email', doctor.email.isEmpty ? '—' : doctor.email),
              _buildDetailRow('Status', doctor.status),
              _buildDetailRow('Working Days', doctor.availableDays.join(', ')),
              _buildDetailRow('Hours', '${doctor.startTime} – ${doctor.endTime}'),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  void _showStaffDetails(StaffMember member) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(member.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Role', member.role),
            _buildDetailRow('Department', member.department),
            _buildDetailRow('Email', member.email.isEmpty ? '—' : member.email),
            _buildDetailRow('Phone', member.phone.isEmpty ? '—' : member.phone),
            _buildDetailRow('Status', member.status),
            if (member.joinDate != null)
              _buildDetailRow('Joined', DateFormat('MMM d, y').format(member.joinDate!)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text('$label:',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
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

  // ── Confirm Dialogs ───────────────────────────────────────────────
  void _confirmDelete(String type, String id, String collection) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_rounded, color: _danger),
            const SizedBox(width: 8),
            const Text('Confirm Delete'),
          ],
        ),
        content: Text('Are you sure you want to delete this $type?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore.collection(collection).doc(id).delete();
              _showSnack('$type deleted');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _danger, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteStaff(String id) =>
      _confirmDelete('staff member', id, 'users');

  void _confirmDisable(String type, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm Disable'),
        content: Text('Disable this $type account?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _databaseService.updateDoctorStatus(id, 'disabled');
              _showSnack('$type account disabled');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _warning, foregroundColor: Colors.white),
            child: const Text('Disable'),
          ),
        ],
      ),
    );
  }

  // ── Backup Dialog ─────────────────────────────────────────────────
  void _showBackupDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Backup Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.backup_rounded, size: 48, color: _accentBlue),
            const SizedBox(height: 14),
            const Text('Create a backup of all hospital data?'),
            const SizedBox(height: 8),
            FutureBuilder<DocumentSnapshot>(
              future:
              _firestore.collection('settings').doc('backup').get(),
              builder: (context, snap) {
                String lastBackup = 'Never';
                if (snap.hasData && snap.data!.exists) {
                  final d = snap.data!.data() as Map<String, dynamic>;
                  if (d['lastBackup'] is Timestamp) {
                    final dt = (d['lastBackup'] as Timestamp).toDate();
                    lastBackup = DateFormat('MMM d, y HH:mm').format(dt);
                  }
                }
                return Text('Last backup: $lastBackup',
                    style:
                    const TextStyle(fontSize: 12, color: _textMid));
              },
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore.collection('settings').doc('backup').set(
                {'lastBackup': FieldValue.serverTimestamp()},
                SetOptions(merge: true),
              );
              _showSnack('✅ Backup completed');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Start Backup'),
          ),
        ],
      ),
    );
  }

  // ── Hospital Info ─────────────────────────────────────────────────
  void _showHospitalInfoDialog(Map<String, dynamic> settings) {
    final nameCtrl    = TextEditingController(
        text: settings['hospitalName'] as String? ?? '');
    final addressCtrl = TextEditingController(
        text: settings['hospitalAddress'] as String? ?? '');
    final phoneCtrl   = TextEditingController(
        text: settings['hospitalPhone'] as String? ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hospital Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFormField(nameCtrl, 'Hospital Name', Icons.business_rounded),
            const SizedBox(height: 10),
            _buildFormField(
                addressCtrl, 'Address', Icons.location_on_rounded, maxLines: 2),
            const SizedBox(height: 10),
            _buildFormField(
                phoneCtrl, 'Phone', Icons.phone_rounded,
                keyboardType: TextInputType.phone),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore
                  .collection('settings')
                  .doc('hospital')
                  .set(
                {
                  'hospitalName': nameCtrl.text.trim(),
                  'hospitalAddress': addressCtrl.text.trim(),
                  'hospitalPhone': phoneCtrl.text.trim(),
                  'updatedAt': FieldValue.serverTimestamp(),
                },
                SetOptions(merge: true),
              );
              _showSnack('Hospital info updated');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Working Hours ─────────────────────────────────────────────────
  void _showWorkingHoursDialog(Map<String, dynamic> settings) {
    final openCtrl =
    TextEditingController(text: settings['openTime'] as String? ?? '08:00');
    final closeCtrl = TextEditingController(
        text: settings['closeTime'] as String? ?? '20:00');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Working Hours'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFormField(openCtrl, 'Opening Time (HH:mm)',
                Icons.access_time_rounded),
            const SizedBox(height: 10),
            _buildFormField(closeCtrl, 'Closing Time (HH:mm)',
                Icons.access_time_filled_rounded),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _firestore
                  .collection('settings')
                  .doc('hospital')
                  .set(
                {
                  'openTime': openCtrl.text.trim(),
                  'closeTime': closeCtrl.text.trim(),
                  'updatedAt': FieldValue.serverTimestamp(),
                },
                SetOptions(merge: true),
              );
              _showSnack('Working hours updated');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Departments ───────────────────────────────────────────────────
  void _showDepartmentsDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Departments'),
        content: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('departments').snapshots(),
            builder: (context, snap) {
              if (!snap.hasData || snap.data!.docs.isEmpty) {
                return const Text('No departments configured.');
              }
              return ListView(
                shrinkWrap: true,
                children: snap.data!.docs.map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  return ListTile(
                    leading: const Icon(Icons.local_hospital_rounded,
                        color: _accentBlue),
                    title: Text(d['name'] as String? ?? doc.id),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_rounded,
                          color: Colors.red),
                      onPressed: () async {
                        await _firestore
                            .collection('departments')
                            .doc(doc.id)
                            .delete();
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
          ElevatedButton(
            onPressed: () => _showAddDepartmentDialog(),
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Add Dept.'),
          ),
        ],
      ),
    );
  }

  void _showAddDepartmentDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Department'),
        content: _buildFormField(
            ctrl, 'Department Name', Icons.local_hospital_rounded),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.isEmpty) return;
              Navigator.pop(context);
              await _firestore.collection('departments').add({
                'name': ctrl.text.trim(),
                'createdAt': FieldValue.serverTimestamp(),
              });
              _showSnack('Department added');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // ── Audit Logs ────────────────────────────────────────────────────
  void _showAuditLogs() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Audit Logs'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('audit_logs')
                .orderBy('timestamp', descending: true)
                .limit(20)
                .snapshots(),
            builder: (context, snap) {
              if (!snap.hasData || snap.data!.docs.isEmpty) {
                return const Center(child: Text('No logs found'));
              }
              return ListView(
                children: snap.data!.docs.map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  DateTime? ts;
                  if (d['timestamp'] is Timestamp) {
                    ts = (d['timestamp'] as Timestamp).toDate();
                  }
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.circle, size: 8,
                        color: _accentBlue),
                    title: Text(d['action'] as String? ?? 'Action',
                        style: const TextStyle(fontSize: 13)),
                    subtitle: ts != null
                        ? Text(DateFormat('MMM d, y HH:mm').format(ts),
                        style: const TextStyle(fontSize: 11))
                        : null,
                  );
                }).toList(),
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  // ── Notifications Panel ───────────────────────────────────────────
  void _showNotificationsPanel() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Notifications',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('notifications')
                    .orderBy('createdAt', descending: true)
                    .limit(20)
                    .snapshots(),
                builder: (context, snap) {
                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return const Center(
                        child: Text('No notifications'));
                  }
                  return ListView(
                    controller: ctrl,
                    children: snap.data!.docs.map((doc) {
                      final d = doc.data() as Map<String, dynamic>;
                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFEFF6FF),
                          child: Icon(Icons.notifications_rounded,
                              color: _accentBlue, size: 20),
                        ),
                        title: Text(d['message'] as String? ?? '',
                            style: const TextStyle(fontSize: 13)),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Admin Profile ─────────────────────────────────────────────────
  void _showAdminProfile() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Admin Profile'),
        content: StreamBuilder<DocumentSnapshot>(
          stream:
          _firestore.collection('settings').doc('hospital').snapshots(),
          builder: (context, snap) {
            final d = snap.hasData && snap.data!.exists
                ? snap.data!.data() as Map<String, dynamic>
                : <String, dynamic>{};
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: _accentBlue,
                  child: Icon(Icons.admin_panel_settings,
                      color: Colors.white, size: 36),
                ),
                const SizedBox(height: 12),
                Text(
                  d['hospitalName'] as String? ??
                      'Hospital Management System',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                  textAlign: TextAlign.center,
                ),
                if ((d['hospitalAddress'] as String? ?? '').isNotEmpty)
                  Text(d['hospitalAddress'] as String,
                      style: const TextStyle(
                          color: _textMid, fontSize: 12),
                      textAlign: TextAlign.center),
                if ((d['hospitalPhone'] as String? ?? '').isNotEmpty)
                  Text(d['hospitalPhone'] as String,
                      style: const TextStyle(
                          color: _textMid, fontSize: 12)),
              ],
            );
          },
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  // ── Search ────────────────────────────────────────────────────────
  void _showSearchDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Search'),
        content: _buildFormField(
            ctrl, 'Search patients, doctors...', Icons.search_rounded),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white),
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  void _showAddUserOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: CircleAvatar(
                backgroundColor: _accentBlue.withValues(alpha: 0.12),
                child: const Icon(Icons.person_add_rounded,
                    color: _accentBlue),
              ),
              title: const Text('Add Patient'),
              onTap: () {
                Navigator.pop(context);
                _showAddPatientDialog();
              },
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: _success.withValues(alpha: 0.12),
                child: const Icon(Icons.medical_services_rounded,
                    color: _success),
              ),
              title: const Text('Add Doctor'),
              onTap: () {
                Navigator.pop(context);
                _showAddDoctorDialog();
              },
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: _purple.withValues(alpha: 0.12),
                child: const Icon(Icons.badge_rounded, color: _purple),
              ),
              title: const Text('Add Staff Member'),
              onTap: () {
                Navigator.pop(context);
                _showAddStaffDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // UTILITY HELPERS
  // =====================================================================
  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: Colors.grey[300]),
          ),
          const SizedBox(height: 12),
          Text(message,
              style: TextStyle(fontSize: 15, color: Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildEmptyMini(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(message,
            style: TextStyle(fontSize: 13, color: Colors.grey[400])),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'available': return _success;
      case 'busy':      return _warning;
      case 'offline':   return _danger;
      case 'disabled':  return Colors.grey;
      default:          return _textMid;
    }
  }

  Color _getAppointmentStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'scheduled':  return _accentBlue;
      case 'confirmed':  return _teal;
      case 'completed':  return _success;
      case 'cancelled':  return _danger;
      default:           return Colors.grey;
    }
  }

  IconData _getAppointmentIcon(String status) {
    switch (status.toLowerCase()) {
      case 'scheduled': return Icons.schedule_rounded;
      case 'confirmed': return Icons.event_available_rounded;
      case 'completed': return Icons.check_circle_rounded;
      case 'cancelled': return Icons.cancel_rounded;
      default:          return Icons.circle;
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24)   return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  String _formatNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}k';
    return n.toString();
  }

  int min(int a, int b) => a < b ? a : b;

  Future<List<String>> _resolveAppointmentNames({
    String? directPatientName,
    String? directDoctorName,
    String? patientId,
    String? doctorId,
  }) async {
    String patientName = directPatientName ?? '';
    String doctorName  = directDoctorName  ?? '';
    if (patientName.isEmpty && patientId != null && patientId.isNotEmpty) {
      try {
        final patDoc = await _firestore.collection('patients').doc(patientId).get();
        if (patDoc.exists) {
          final d = patDoc.data()!;
          final first = d['firstName'] as String? ?? '';
          final last  = d['lastName']  as String? ?? '';
          final full  = '$first $last'.trim();
          patientName = full.isNotEmpty ? full : (d['name'] as String? ?? '');
        }

        if (patientName.isEmpty) {
          final userDoc = await _firestore.collection('users').doc(patientId).get();
          if (userDoc.exists) {
            final d = userDoc.data()!;
            final first = d['firstName'] as String? ?? '';
            final last  = d['lastName']  as String? ?? '';
            final full  = '$first $last'.trim();
            patientName = full.isNotEmpty ? full : (d['name'] as String? ?? '');
          }
        }
      } catch (_) {}
    }

    if (doctorName.isEmpty && doctorId != null && doctorId.isNotEmpty) {
      try {
        final docDoc = await _firestore.collection('users').doc(doctorId).get();
        if (docDoc.exists) {
          final d = docDoc.data()!;
          final first = d['firstName'] as String? ?? '';
          final last  = d['lastName']  as String? ?? '';
          final full  = '$first $last'.trim();
          doctorName = full.isNotEmpty ? full : (d['name'] as String? ?? '');
        }
      } catch (_) {}
    }

    return [
      patientName.isNotEmpty ? patientName : 'Unknown Patient',
      doctorName.isNotEmpty  ? doctorName  : 'Unknown Doctor',
    ];
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
      ),
    );
  }
}


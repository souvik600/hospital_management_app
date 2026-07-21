import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:intl/intl.dart';

import '../../utils/constants.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({Key? key}) : super(key: key);

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final DatabaseService _db = DatabaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = true;

  // Stats from Firebase
  int _totalPatients = 0;
  int _totalDoctors = 0;
  int _todayAppointments = 0;
  int _pendingBills = 0;

  // Appointment breakdown
  int _completedAppointments = 0;
  int _scheduledAppointments = 0;
  int _cancelledAppointments = 0;

  // Financial
  double _totalBilled = 0;
  double _totalCollected = 0;
  double _totalPending = 0;

  // Payment methods
  Map<String, double> _paymentMethods = {};

  // Monthly patients (last 6 months)
  List<_MonthStat> _monthlyPatients = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _loadStats(),
      _loadAppointmentBreakdown(),
      _loadFinancials(),
      _loadMonthlyPatients(),
    ]);
    setState(() => _isLoading = false);
  }

  Future<void> _loadStats() async {
    final stats = await _db.getDashboardStats();
    _totalPatients = stats['totalPatients'] ?? 0;
    _totalDoctors = stats['totalDoctors'] ?? 0;
    _todayAppointments = stats['todayAppointments'] ?? 0;
    _pendingBills = stats['pendingBills'] ?? 0;
  }

  Future<void> _loadAppointmentBreakdown() async {
    try {
      final snap = await _firestore.collection('appointments').get();
      int completed = 0, scheduled = 0, cancelled = 0;
      for (final doc in snap.docs) {
        final status = doc.data()['status'] as String? ?? '';
        if (status == 'completed') completed++;
        else if (status == 'scheduled' || status == 'confirmed') scheduled++;
        else if (status == 'cancelled') cancelled++;
      }
      _completedAppointments = completed;
      _scheduledAppointments = scheduled;
      _cancelledAppointments = cancelled;
    } catch (_) {}
  }

  Future<void> _loadFinancials() async {
    try {
      final snap = await _firestore.collection('bills').get();
      double total = 0, collected = 0, pending = 0;
      Map<String, double> methods = {};

      for (final doc in snap.docs) {
        final data = doc.data();
        final amount = (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
        final status = data['paymentStatus'] as String? ?? 'pending';
        final method = data['paymentMethod'] as String? ?? '';

        total += amount;
        if (status == 'paid') {
          collected += amount;
          if (method.isNotEmpty) {
            methods[method] = (methods[method] ?? 0) + amount;
          }
        } else {
          pending += amount;
        }
      }

      _totalBilled = total;
      _totalCollected = collected;
      _totalPending = pending;
      _paymentMethods = methods;
    } catch (_) {}
  }

  Future<void> _loadMonthlyPatients() async {
    try {
      final now = DateTime.now();
      List<_MonthStat> stats = [];

      for (int i = 5; i >= 0; i--) {
        final month = DateTime(now.year, now.month - i, 1);
        final nextMonth = DateTime(now.year, now.month - i + 1, 1);

        final snap = await _firestore
            .collection('patients')
            .where('registrationDate',
            isGreaterThanOrEqualTo: Timestamp.fromDate(month))
            .where('registrationDate',
            isLessThan: Timestamp.fromDate(nextMonth))
            .get();

        stats.add(_MonthStat(
          label: DateFormat('MMM').format(month),
          count: snap.docs.length,
        ));
      }
      _monthlyPatients = stats;
    } catch (_) {
      // If registrationDate field doesn't exist, skip chart
      _monthlyPatients = [];
    }
  }

  String _formatCurrency(double amount) {
    return NumberFormat('#,##0').format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        title: const Text(
          'Reports & Analytics',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAll,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
          child: CircularProgressIndicator(color: AppColors.primaryBlue))
          : RefreshIndicator(
        onRefresh: _loadAll,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Overview'),
              const SizedBox(height: 12),
              _buildOverviewCards(),
              const SizedBox(height: 24),

              _sectionTitle('Appointments'),
              const SizedBox(height: 12),
              _buildAppointmentBreakdown(),
              const SizedBox(height: 24),

              _sectionTitle('Financial Summary'),
              const SizedBox(height: 12),
              _buildFinancialSummary(),
              const SizedBox(height: 24),

              if (_paymentMethods.isNotEmpty) ...[
                _sectionTitle('Payment Methods'),
                const SizedBox(height: 12),
                _buildPaymentMethods(),
                const SizedBox(height: 24),
              ],

              if (_monthlyPatients.isNotEmpty) ...[
                _sectionTitle('New Patients (Last 6 Months)'),
                const SizedBox(height: 12),
                _buildMonthlyChart(),
                const SizedBox(height: 24),
              ],

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
        letterSpacing: 0.2,
      ),
    );
  }

  // ── Overview 4 cards ──────────────────────────────────────────
  Widget _buildOverviewCards() {
    return Column(
      children: [
        _statRow(
          _StatItem('Total Patients', '$_totalPatients',
              Icons.people_alt_outlined, AppColors.primaryBlue),
          _StatItem('Total Doctors', '$_totalDoctors',
              Icons.medical_services_outlined, AppColors.accentTeal),
        ),
        const SizedBox(height: 12),
        _statRow(
          _StatItem("Today's Appts", '$_todayAppointments',
              Icons.calendar_today_outlined, AppColors.accentOrange),
          _StatItem('Pending Bills', '$_pendingBills',
              Icons.receipt_long_outlined, AppColors.accentRed),
        ),
      ],
    );
  }

  Widget _statRow(_StatItem a, _StatItem b) {
    return Row(
      children: [
        Expanded(child: _buildStatCard(a)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(b)),
      ],
    );
  }

  Widget _buildStatCard(_StatItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: item.color.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: item.color.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Appointment Breakdown ─────────────────────────────────────
  Widget _buildAppointmentBreakdown() {
    final total =
        _completedAppointments + _scheduledAppointments + _cancelledAppointments;

    return _card(
      child: Column(
        children: [
          _appointmentRow('Completed', _completedAppointments, total,
              AppColors.success),
          const SizedBox(height: 10),
          _appointmentRow('Scheduled / Confirmed', _scheduledAppointments,
              total, AppColors.info),
          const SizedBox(height: 10),
          _appointmentRow(
              'Cancelled', _cancelledAppointments, total, AppColors.error),
          if (total > 0) ...[
            const SizedBox(height: 10),
            const Divider(),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                Text('$total',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ],
          if (total == 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('No appointment data found.',
                  style: TextStyle(color: AppColors.textMedium, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _appointmentRow(
      String label, int count, int total, Color color) {
    final pct = total == 0 ? 0.0 : count / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w500,
                    color: AppColors.textDark)),
            Text('$count  (${(pct * 100).toStringAsFixed(0)}%)',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 6,
            backgroundColor: AppColors.dividerGray,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  // ── Financial Summary ─────────────────────────────────────────
  Widget _buildFinancialSummary() {
    final collectionRate =
    _totalBilled == 0 ? 0.0 : (_totalCollected / _totalBilled);

    return _card(
      child: Column(
        children: [
          _finRow('Total Billed', _totalBilled, AppColors.primaryBlue),
          const Divider(height: 20),
          _finRow('Collected', _totalCollected, AppColors.success),
          const SizedBox(height: 8),
          _finRow('Pending', _totalPending, AppColors.accentRed),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Collection Rate',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark)),
              Text(
                '${(collectionRate * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: collectionRate >= 0.8
                      ? AppColors.success
                      : AppColors.accentOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: collectionRate,
              minHeight: 8,
              backgroundColor: AppColors.dividerGray,
              valueColor: AlwaysStoppedAnimation<Color>(
                collectionRate >= 0.8
                    ? AppColors.success
                    : AppColors.accentOrange,
              ),
            ),
          ),
          if (_totalBilled == 0)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text('No billing data found.',
                  style: TextStyle(
                      color: AppColors.textMedium, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _finRow(String label, double amount, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textDark)),
        Text(
          '\$${_formatCurrency(amount)}',
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }

  // ── Payment Methods ───────────────────────────────────────────
  Widget _buildPaymentMethods() {
    final sorted = _paymentMethods.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = _paymentMethods.values.fold(0.0, (a, b) => a + b);

    return _card(
      child: Column(
        children: sorted.map((e) {
          final pct = total == 0 ? 0.0 : e.value / total;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textDark)),
                    Text('\$${_formatCurrency(e.value)}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryBlue)),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 6,
                    backgroundColor: AppColors.dividerGray,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.secondaryBlue),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Monthly Patients Bar Chart (manual, no fl_chart needed) ──
  Widget _buildMonthlyChart() {
    final maxVal = _monthlyPatients.map((e) => e.count).fold(0, (a, b) => a > b ? a : b);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _monthlyPatients.map((stat) {
              final barHeight = maxVal == 0
                  ? 0.0
                  : (stat.count / maxVal) * 100.0;
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${stat.count}',
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlue),
                  ),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    width: 32,
                    height: barHeight.clamp(4.0, 100.0),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(stat.label,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMedium)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Shared card wrapper ───────────────────────────────────────
  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ── Data models ───────────────────────────────────────────────
class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  _StatItem(this.label, this.value, this.icon, this.color);
}

class _MonthStat {
  final String label;
  final int count;
  _MonthStat({required this.label, required this.count});
}
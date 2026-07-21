import 'package:flutter/material.dart';
import 'package:hospital_management_app/models/doctor.dart';
import 'package:hospital_management_app/screens/patient/appointment_booking.dart';
import 'package:hospital_management_app/screens/patient/find_doctor_screen.dart';

// ─── Color tokens (shared) ───────────────────────────────────────
class _C {
  static const bg        = Color(0xFFF5F7FA);
  static const card      = Color(0xFFFFFFFF);
  static const primary   = Color(0xFF2E5C8A);
  static const primaryL  = Color(0xFFE8F1F9);
  static const accent    = Color(0xFF26A69A);
  static const accentL   = Color(0xFFE0F2F1);
  static const textDark  = Color(0xFF1A2332);
  static const textMid   = Color(0xFF6B7A8D);
  static const textLight = Color(0xFF9AA5B4);
  static const border    = Color(0xFFE5EAF0);
  static const success   = Color(0xFF4CAF50);
  static const warn      = Color(0xFFFF9800);
  static const successL  = Color(0xFFE8F5E9);
}

class DoctorDetailsScreen extends StatelessWidget {
  final Doctor doctor;

  const DoctorDetailsScreen({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final isAvailable = doctor.status == 'available';

    return Scaffold(
      backgroundColor: _C.bg,
      body: CustomScrollView(
        slivers: [
          // ─── SliverAppBar ──────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: _C.primary,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text(
              'Doctor Profile',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1E3F6F), Color(0xFF2E5C8A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Avatar
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: _C.primaryL,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          doctor.fullName.isNotEmpty
                              ? doctor.fullName[0].toUpperCase()
                              : 'D',
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: _C.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Dr. ${doctor.fullName}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          AppSpecializations.iconFor(doctor.specialization),
                          size: 13,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          doctor.specialization,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: isAvailable ? _C.success : _C.warn,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isAvailable ? 'Available' : 'Busy',
                          style: TextStyle(
                            color: isAvailable ? _C.success : _C.warn,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),

          // ─── Content ────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Stat row
                  _buildStatRow(),
                  const SizedBox(height: 24),

                  // Professional info
                  _sectionTitle('Professional Information'),
                  const SizedBox(height: 10),
                  _buildInfoCard([
                    _infoRow(Icons.badge_outlined,
                        'License', doctor.licenseNumber),
                    _infoRow(Icons.school_outlined,
                        'Qualification', doctor.qualification),
                    _infoRow(Icons.attach_money_rounded,
                        'Consultation Fee', '৳ ${doctor.consultationFee}'),
                  ]),
                  const SizedBox(height: 20),

                  // Contact info
                  _sectionTitle('Contact Information'),
                  const SizedBox(height: 10),
                  _buildInfoCard([
                    _infoRow(Icons.email_outlined,
                        'Email', doctor.email),
                    _infoRow(Icons.phone_outlined,
                        'Phone', doctor.phone.isNotEmpty ? doctor.phone : '—'),
                  ]),
                  const SizedBox(height: 20),

                  // Availability
                  _sectionTitle('Availability'),
                  const SizedBox(height: 10),
                  _buildAvailabilityCard(),
                  const SizedBox(height: 28),

                  // CTA Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AppointmentBooking(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.calendar_month_rounded, size: 20),
                      label: const Text(
                        'Book Appointment',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _C.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Stat Row ────────────────────────────────────────────────
  Widget _buildStatRow() {
    return Row(
      children: [
        _statCard(
          '${doctor.experienceYears}+',
          'Years Exp.',
          Icons.work_outline_rounded,
          _C.primary,
          _C.primaryL,
        ),
        const SizedBox(width: 10),
        _statCard(
          doctor.status == 'available' ? 'Open' : 'Busy',
          'Status',
          Icons.circle,
          doctor.status == 'available' ? _C.success : _C.warn,
          doctor.status == 'available' ? _C.successL : const Color(0xFFFFF3E0),
        ),
        const SizedBox(width: 10),
        _statCard(
          '4.8',
          'Rating',
          Icons.star_rounded,
          const Color(0xFFF59E0B),
          const Color(0xFFFFFBEB),
        ),
      ],
    );
  }

  Widget _statCard(String value, String label, IconData icon,
      Color color, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: _C.textMid),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Section Title ───────────────────────────────────────────
  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: _C.textDark,
      ),
    );
  }

  // ─── Info Card ───────────────────────────────────────────────
  Widget _buildInfoCard(List<Widget> rows) {
    return Container(
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1)
              const Divider(height: 1, color: _C.border, indent: 16, endIndent: 16),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 17, color: _C.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: _C.textMid,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '—',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _C.textDark,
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

  // ─── Availability Card ───────────────────────────────────────
  Widget _buildAvailabilityCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time range
          Row(
            children: [
              const Icon(Icons.access_time_rounded,
                  size: 17, color: _C.primary),
              const SizedBox(width: 10),
              Text(
                '${doctor.startTime} — ${doctor.endTime}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _C.textDark,
                ),
              ),
            ],
          ),

          if (doctor.availableDays.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: _C.border),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: doctor.availableDays.map((day) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: _C.primaryL,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _C.primary.withOpacity(0.2)),
                  ),
                  child: Text(
                    day,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _C.primary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:hospital_management_app/models/doctor.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:hospital_management_app/screens/patient/doctor_details_screen.dart';

class _C {
  static const bg        = Color(0xFFF5F7FA);
  static const card      = Color(0xFFFFFFFF);
  static const primary   = Color(0xFF2E5C8A);
  static const primaryL  = Color(0xFFE8F1F9);
  static const accent    = Color(0xFF26A69A);
  static const textDark  = Color(0xFF1A2332);
  static const textMid   = Color(0xFF6B7A8D);
  static const textLight = Color(0xFF9AA5B4);
  static const border    = Color(0xFFE5EAF0);
  static const success   = Color(0xFF4CAF50);
  static const warn      = Color(0xFFFF9800);
}

class AppSpecializations {
  static const List<Map<String, dynamic>> list = [
    {'label': 'General Physician', 'icon': Icons.local_hospital_outlined},
    {'label': 'Cardiologist',      'icon': Icons.favorite_border},
    {'label': 'Dermatologist',     'icon': Icons.spa_outlined},
    {'label': 'Neurologist',       'icon': Icons.psychology_outlined},
    {'label': 'Orthopedic',        'icon': Icons.accessibility_new_outlined},
    {'label': 'Pediatrician',      'icon': Icons.child_care_outlined},
    {'label': 'Psychiatrist',      'icon': Icons.self_improvement_outlined},
    {'label': 'Surgeon',           'icon': Icons.medical_services_outlined},
  ];

  static List<String> get labels => list.map((s) => s['label'] as String).toList();
  static IconData iconFor(String label) {
    final match = list.where((s) => s['label'] == label);
    return match.isNotEmpty ? match.first['icon'] as IconData : Icons.medical_services_outlined;
  }
}

class FindDoctorScreen extends StatefulWidget {
  const FindDoctorScreen({super.key});

  @override
  State<FindDoctorScreen> createState() => _FindDoctorScreenState();
}

class _FindDoctorScreenState extends State<FindDoctorScreen>
    with SingleTickerProviderStateMixin {
  final DatabaseService _db = DatabaseService();
  final TextEditingController _searchCtrl = TextEditingController();

  String? _selectedSpec; // null = All
  String _searchQuery = '';

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 280));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Stream<List<Doctor>> get _doctorStream => _selectedSpec == null
      ? _db.getAllDoctors()
      : _db.getDoctorsBySpecialization(_selectedSpec!);

  List<Doctor> _applySearch(List<Doctor> doctors) {
    if (_searchQuery.isEmpty) return doctors;
    final q = _searchQuery.toLowerCase();
    return doctors.where((d) =>
    d.fullName.toLowerCase().contains(q) ||
        d.specialization.toLowerCase().contains(q) ||
        d.qualification.toLowerCase().contains(q)).toList();
  }

  // ─── Build ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: _buildAppBar(),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Column(
          children: [
            _buildSearchBar(),
            _buildSpecFilter(),
            Expanded(child: _buildDoctorList()),
          ],
        ),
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
        'Find a Doctor',
        style: TextStyle(
            color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _C.border.withOpacity(0.4)),
      ),
    );
  }

  // ─── Search Bar ──────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      color: _C.card,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: const TextStyle(fontSize: 14, color: _C.textDark),
        decoration: InputDecoration(
          hintText: 'Search by name, specialization…',
          hintStyle: const TextStyle(color: _C.textLight, fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded,
              color: _C.textMid, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.close_rounded,
                color: _C.textMid, size: 18),
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _searchQuery = '');
            },
          )
              : null,
          filled: true,
          fillColor: _C.bg,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
        ),
      ),
    );
  }

  Widget _buildSpecFilter() {
    return Container(
      color: _C.card,
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            // "All" chip
            _filterChip('All', null, Icons.grid_view_rounded),
            const SizedBox(width: 8),
            ...AppSpecializations.list.map((s) {
              final label = s['label'] as String;
              final icon  = s['icon'] as IconData;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _filterChip(label, label, icon),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, String? value, IconData icon) {
    final selected = _selectedSpec == value;
    return GestureDetector(
      onTap: () {
        _fadeCtrl.reset();
        setState(() => _selectedSpec = value);
        _fadeCtrl.forward();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _C.primary : _C.bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? _C.primary : _C.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 13,
                color: selected ? Colors.white : _C.textMid),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: selected ? Colors.white : _C.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Doctor List ─────────────────────────────────────────────
  Widget _buildDoctorList() {
    return StreamBuilder<List<Doctor>>(
      stream: _doctorStream,
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: _C.primary));
        }
        if (snap.hasError) {
          return _emptyState(Icons.error_outline, 'Could not load doctors');
        }

        final doctors = _applySearch(snap.data ?? []);

        if (doctors.isEmpty) {
          return _emptyState(
            _searchQuery.isNotEmpty
                ? Icons.search_off_rounded
                : Icons.person_off_outlined,
            _searchQuery.isNotEmpty
                ? 'No results for "$_searchQuery"'
                : _selectedSpec != null
                ? 'No doctors for $_selectedSpec'
                : 'No doctors available',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: doctors.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _doctorCard(doctors[i]),
        );
      },
    );
  }

  // ─── Doctor Card ─────────────────────────────────────────────
  Widget _doctorCard(Doctor doctor) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DoctorDetailsScreen(doctor: doctor),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: _C.primaryL,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  doctor.fullName.isNotEmpty
                      ? doctor.fullName[0].toUpperCase()
                      : 'D',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: _C.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dr. ${doctor.fullName}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _C.textDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        AppSpecializations.iconFor(doctor.specialization),
                        size: 12,
                        color: _C.accent,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          doctor.specialization,
                          style: const TextStyle(
                              fontSize: 12,
                              color: _C.accent,
                              fontWeight: FontWeight.w500),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _pill(Icons.work_outline,
                          '${doctor.experienceYears} yrs', false),
                      const SizedBox(width: 8),
                      _pill(Icons.attach_money,
                          '${doctor.consultationFee}', true),
                      const Spacer(),
                      // Status dot
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: doctor.status == 'available'
                              ? _C.success
                              : _C.warn,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        doctor.status == 'available' ? 'Available' : 'Busy',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: doctor.status == 'available'
                              ? _C.success
                              : _C.warn,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded,
                color: _C.textLight, size: 20),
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
          Icon(icon,
              size: 11,
              color: green ? _C.success : _C.textMid),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: green ? _C.success : _C.textMid,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(IconData icon, String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: _C.border),
          const SizedBox(height: 16),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: _C.textMid),
          ),
        ],
      ),
    );
  }
}
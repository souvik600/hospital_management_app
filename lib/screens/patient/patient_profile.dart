import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:hospital_management_app/models/patient.dart';
import 'package:hospital_management_app/models/appointment.dart';
import 'package:hospital_management_app/models/prescription.dart';
import 'package:hospital_management_app/services/auth_service.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';

// ─── Design tokens ───────────────────────────────────────────
class _T {
  static const bg        = Color(0xFFF4F6FB);
  static const card      = Color(0xFFFFFFFF);
  static const primary   = Color(0xFF1C4E80);
  static const primaryL  = Color(0xFFE6EEF7);
  static const accent    = Color(0xFF0EA5E9);
  static const danger    = Color(0xFFEF4444);
  static const dangerL   = Color(0xFFFEF2F2);
  static const success   = Color(0xFF22C55E);
  static const successL  = Color(0xFFF0FDF4);
  static const warn      = Color(0xFFF59E0B);
  static const warnL     = Color(0xFFFFFBEB);
  static const purple    = Color(0xFF8B5CF6);
  static const purpleL   = Color(0xFFF5F3FF);
  static const teal      = Color(0xFF14B8A6);
  static const tealL     = Color(0xFFF0FDFA);
  static const textDark  = Color(0xFF0F172A);
  static const textMid   = Color(0xFF64748B);
  static const textLight = Color(0xFFB0BEC5);
  static const border    = Color(0xFFE8EDF4);
  static const divider   = Color(0xFFF1F5F9);
}

class PatientProfile extends StatefulWidget {
  const PatientProfile({super.key});

  @override
  State<PatientProfile> createState() => _PatientProfileState();
}

class _PatientProfileState extends State<PatientProfile>
    with SingleTickerProviderStateMixin {
  final DatabaseService _db = DatabaseService();
  late TabController _tabCtrl;

  Patient? _patient;
  bool _isLoading = true;
  bool _isEditing = false;
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  // Controllers
  final _firstNameCtrl   = TextEditingController();
  final _lastNameCtrl    = TextEditingController();
  final _phoneCtrl       = TextEditingController();
  final _addressCtrl     = TextEditingController();
  final _emergencyCtrl   = TextEditingController();
  final _emergencyNameCtrl = TextEditingController();
  final _emergencyRelCtrl  = TextEditingController();
  final _allergyCtrl     = TextEditingController();
  final _conditionCtrl   = TextEditingController();
  final _medicationCtrl  = TextEditingController();

  String _bloodGroup = 'A+';
  List<String> _allergies          = [];
  List<String> _chronicConditions  = [];
  final List<String> _medications  = [];

  final List<String> _bloodGroups = [
    'A+','A-','B+','B-','AB+','AB-','O+','O-'
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _loadPatient();
  }

  Future<void> _loadPatient() async {
    final uid = context.read<AuthService>().currentUser?.uid;
    if (uid == null) return;
    setState(() => _isLoading = true);
    try {
      final p = await _db.getPatient(uid);
      if (p != null) {
        setState(() { _patient = p; _populate(); });
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  void _populate() {
    if (_patient == null) return;
    _firstNameCtrl.text  = _patient!.firstName;
    _lastNameCtrl.text   = _patient!.lastName;
    _phoneCtrl.text      = _patient!.phone;
    _addressCtrl.text    = _patient!.address;
    _emergencyCtrl.text  = _patient!.emergencyContact;
    _bloodGroup          = _patient!.bloodGroup;
    _allergies           = List.from(_patient!.allergies);
    _chronicConditions   = List.from(_patient!.chronicConditions);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    for (final c in [
      _firstNameCtrl,_lastNameCtrl,_phoneCtrl,_addressCtrl,
      _emergencyCtrl,_emergencyNameCtrl,_emergencyRelCtrl,
      _allergyCtrl,_conditionCtrl,_medicationCtrl,
    ]) { c.dispose(); }
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _T.bg,
        body: Center(child: CircularProgressIndicator(color: _T.primary)),
      );
    }
    if (_patient == null) {
      return const Scaffold(
        backgroundColor: _T.bg,
        body: Center(child: Text('Patient data not found')),
      );
    }

    return Scaffold(
      backgroundColor: _T.bg,
      body: NestedScrollView(
        headerSliverBuilder: (ctx, inner) => [_buildSliverHeader()],
        body: Column(
          children: [
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  _tabPersonal(),
                  _tabMedical(),
                  _tabHistory(),
                  _tabDocuments(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Sliver Header ──────────────────────────────────────────
  Widget _buildSliverHeader() {
    return SliverAppBar(
      expandedHeight: 240,
      pinned: true,
      backgroundColor: _T.primary,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        if (!_isEditing)
          _appbarBtn(Icons.edit_outlined, () => setState(() => _isEditing = true))
        else ...[
          TextButton(
            onPressed: () => setState(() { _isEditing = false; _populate(); }),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
          ),
          TextButton(
            onPressed: _saveProfile,
            child: const Text('Save',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: _buildHeroHeader(),
      ),
    );
  }

  Widget _appbarBtn(IconData icon, VoidCallback onTap) {
    return IconButton(
      icon: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
      onPressed: onTap,
    );
  }

  Widget _buildHeroHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C4E80), Color(0xFF1565A8)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
          child: Row(
            children: [
              // Avatar
              Stack(
                children: [
                  Container(
                    width: 88, height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4), width: 3),
                    ),
                    child: CircleAvatar(
                      radius: 42,
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                      backgroundImage: _imageFile != null
                          ? FileImage(_imageFile!) as ImageProvider
                          : (_patient?.profileImageUrl != null
                          ? CachedNetworkImageProvider(
                          _patient!.profileImageUrl!)
                          : null),
                      child: (_imageFile == null &&
                          _patient?.profileImageUrl == null)
                          ? Text(
                        _patient?.firstName
                            .substring(0, 1)
                            .toUpperCase() ??
                            '?',
                        style: const TextStyle(
                            fontSize: 36,
                            color: Colors.white,
                            fontWeight: FontWeight.w700),
                      )
                          : null,
                    ),
                  ),
                  if (_isEditing)
                    Positioned(
                      bottom: 0, right: 0,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            color: _T.accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _patient!.fullName,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _patient!.email,
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.75)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _heroBadge(
                          _patient!.bloodGroup,
                          Icons.bloodtype_rounded,
                          _T.danger,
                        ),
                        const SizedBox(width: 8),
                        _heroBadge(
                          '${_patient!.age} yrs',
                          Icons.cake_outlined,
                          _T.accent,
                        ),
                        const SizedBox(width: 8),
                        _heroBadge(
                          _patient!.gender,
                          Icons.person_outline_rounded,
                          _T.teal,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroBadge(String text, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // ─── Tab Bar ────────────────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      color: _T.card,
      child: TabBar(
        controller: _tabCtrl,
        labelColor: _T.primary,
        unselectedLabelColor: _T.textMid,
        indicatorColor: _T.primary,
        indicatorWeight: 2.5,
        labelStyle: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        tabs: const [
          Tab(text: 'Personal'),
          Tab(text: 'Medical'),
          Tab(text: 'History'),
          Tab(text: 'Documents'),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 1 — Personal
  // ═══════════════════════════════════════════════════════════
  Widget _tabPersonal() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Personal Info Card
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader('Personal Information', Icons.person_outline_rounded,
                    _T.primary,
                    trailing: _verifiedBadge()),
                const SizedBox(height: 16),
                if (_isEditing) ...[
                  Row(
                    children: [
                      Expanded(
                          child: _field('First Name',
                              _firstNameCtrl, Icons.person_outline)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _field(
                              'Last Name', _lastNameCtrl, Icons.person_outline)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _field('Phone', _phoneCtrl, Icons.phone_outlined,
                      keyboard: TextInputType.phone),
                  const SizedBox(height: 12),
                  _field('Address', _addressCtrl, Icons.location_on_outlined,
                      maxLines: 2),
                ] else ...[
                  _infoRow('Patient ID', '#${_patient!.id.substring(0, 8).toUpperCase()}'),
                  _infoRow('Full Name', _patient!.fullName),
                  _infoRow('Email', _patient!.email),
                  _infoRow('Phone', '+880 ${_patient!.phone}'),
                  _infoRow('Date of Birth',
                      DateFormat('MMMM d, y').format(_patient!.dateOfBirth)),
                  _infoRow('Gender', _patient!.gender),
                  _infoRow('Address', _patient!.address),
                  _infoRow('Member Since',
                      DateFormat('MMMM y').format(_patient!.registrationDate)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Emergency Contact Card
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader('Emergency Contact',
                    Icons.emergency_outlined, _T.danger),
                const SizedBox(height: 16),
                if (_isEditing) ...[
                  _field('Contact Name', _emergencyNameCtrl, Icons.person_outline),
                  const SizedBox(height: 12),
                  _field('Relationship', _emergencyRelCtrl,
                      Icons.family_restroom_outlined),
                  const SizedBox(height: 12),
                  _field('Phone Number', _emergencyCtrl, Icons.phone_outlined,
                      keyboard: TextInputType.phone),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _T.dangerL,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _T.danger.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _T.danger.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.phone_in_talk_rounded,
                              color: _T.danger, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Emergency Number',
                                  style: TextStyle(
                                      fontSize: 11, color: _T.textMid)),
                              Text(
                                '+880 ${_patient!.emergencyContact}',
                                style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: _T.textDark),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 36, height: 36,
                          decoration: const BoxDecoration(
                              color: _T.danger, shape: BoxShape.circle),
                          child: const Icon(Icons.call_rounded,
                              color: Colors.white, size: 16),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Settings Card
          _card(
            child: Column(
              children: [
                _settingsRow(Icons.lock_outline_rounded, 'Change Password',
                    _T.primary, _showChangePasswordDialog),
                _divider(),
                _settingsRow(Icons.notifications_outlined,
                    'Notification Settings', _T.accent, () {}),
                _divider(),
                _settingsRow(Icons.privacy_tip_outlined, 'Privacy Settings',
                    _T.purple, () {}),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 2 — Medical
  // ═══════════════════════════════════════════════════════════
  Widget _tabMedical() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Blood Group
          _card(
            child: Row(
              children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    color: _T.dangerL,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.bloodtype_rounded,
                      color: _T.danger, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Blood Group',
                          style: TextStyle(fontSize: 12, color: _T.textMid)),
                      const SizedBox(height: 4),
                      if (_isEditing)
                        DropdownButtonFormField<String>(
                          value: _bloodGroup,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                          ),
                          items: _bloodGroups
                              .map((g) => DropdownMenuItem(
                              value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _bloodGroup = v!),
                        )
                      else
                        Text(
                          _patient!.bloodGroup,
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: _T.danger,
                              letterSpacing: -0.5),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Allergies
          _medicalChipCard(
            title: 'Allergies',
            icon: Icons.warning_amber_rounded,
            iconColor: _T.warn,
            items: _allergies,
            chipColor: _T.warnL,
            chipTextColor: _T.warn,
            emptyText: 'No known allergies',
            emptyColor: _T.successL,
            emptyTextColor: _T.success,
            emptyIcon: Icons.check_circle_rounded,
            onAdd: () => _addItemDialog('Add Allergy', _allergyCtrl,
                    (v) => setState(() => _allergies.add(v))),
            onDelete: (v) => setState(() => _allergies.remove(v)),
          ),
          const SizedBox(height: 14),

          // Chronic Conditions
          _medicalChipCard(
            title: 'Chronic Conditions',
            icon: Icons.medical_services_outlined,
            iconColor: _T.accent,
            items: _chronicConditions,
            chipColor: _T.primaryL,
            chipTextColor: _T.primary,
            emptyText: 'No chronic conditions',
            emptyColor: _T.divider,
            emptyTextColor: _T.textMid,
            emptyIcon: Icons.info_outline_rounded,
            onAdd: () => _addItemDialog('Add Condition', _conditionCtrl,
                    (v) => setState(() => _chronicConditions.add(v))),
            onDelete: (v) => setState(() => _chronicConditions.remove(v)),
          ),
          const SizedBox(height: 14),

          // Current Medications
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader('Current Medications',
                    Icons.medication_outlined, _T.purple,
                    trailing: _isEditing
                        ? _addBtn(() => _addItemDialog(
                        'Add Medication', _medicationCtrl,
                            (v) => setState(() => _medications.add(v))))
                        : null),
                const SizedBox(height: 12),
                if (_medications.isEmpty)
                  _emptyChip('No current medications',
                      _T.divider, _T.textMid, Icons.info_outline_rounded)
                else
                  ...(_medications.map((m) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: _T.purpleL,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: _T.purple.withValues(alpha: 0.18)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.medication_liquid_outlined,
                            color: _T.purple, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(m,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: _T.textDark)),
                        ),
                        if (_isEditing)
                          GestureDetector(
                            onTap: () =>
                                setState(() => _medications.remove(m)),
                            child: const Icon(Icons.close_rounded,
                                size: 16, color: _T.textMid),
                          ),
                      ],
                    ),
                  ))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _medicalChipCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<String> items,
    required Color chipColor,
    required Color chipTextColor,
    required String emptyText,
    required Color emptyColor,
    required Color emptyTextColor,
    required IconData emptyIcon,
    required VoidCallback onAdd,
    required Function(String) onDelete,
  }) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(title, icon, iconColor,
              trailing: _isEditing ? _addBtn(onAdd) : null),
          const SizedBox(height: 12),
          if (items.isEmpty)
            _emptyChip(emptyText, emptyColor, emptyTextColor, emptyIcon)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items.map((item) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: chipTextColor.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(item,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: chipTextColor)),
                      if (_isEditing) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => onDelete(item),
                          child: Icon(Icons.close_rounded,
                              size: 14, color: chipTextColor),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _emptyChip(
      String text, Color bg, Color textColor, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 8),
          Text(text,
              style: TextStyle(
                  fontSize: 13,
                  color: textColor,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 3 — History
  // ═══════════════════════════════════════════════════════════
  Widget _tabHistory() {
    final uid = context.read<AuthService>().currentUser?.uid ?? '';
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: _T.card,
            child: const TabBar(
              labelColor: _T.primary,
              unselectedLabelColor: _T.textMid,
              indicatorColor: _T.primary,
              indicatorWeight: 2,
              labelStyle:
              TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              tabs: [
                Tab(text: 'Appointments'),
                Tab(text: 'Prescriptions'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _appointmentHistory(uid),
                _prescriptionHistory(uid),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _appointmentHistory(String uid) {
    return StreamBuilder<List<Appointment>>(
      stream: _db.getPatientAppointments(uid),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: _T.primary));
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return _emptyState(
              Icons.calendar_today_outlined, 'No appointment history');
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _appointmentCard(list[i]),
        );
      },
    );
  }

  Widget _appointmentCard(Appointment appt) {
    final statusColor = _statusColor(appt.status);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _T.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _T.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_statusIcon(appt.status),
                color: statusColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder(
                  future: _db.getDoctor(appt.doctorId),
                  builder: (ctx, snap) => Text(
                    snap.hasData
                        ? 'Dr. ${snap.data!.fullName}'
                        : 'Loading…',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _T.textDark),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('MMM d, y · h:mm a')
                      .format(appt.appointmentDate),
                  style: const TextStyle(
                      fontSize: 11, color: _T.textMid),
                ),
                const SizedBox(height: 2),
                Text(
                  appt.reason,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11, color: _T.textMid),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              appt.status.toUpperCase(),
              style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: statusColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _prescriptionHistory(String uid) {
    return StreamBuilder<List<Prescription>>(
      stream: _db.getPatientPrescriptions(uid),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: _T.primary));
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return _emptyState(
              Icons.medication_outlined, 'No prescription history');
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _prescriptionCard(list[i]),
        );
      },
    );
  }

  Widget _prescriptionCard(Prescription rx) {
    return Container(
      decoration: BoxDecoration(
        color: _T.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _T.border),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: _T.successL,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.medication_rounded,
              color: _T.success, size: 20),
        ),
        title: Text(
          'Rx #${rx.id.substring(0, 8).toUpperCase()}',
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _T.textDark),
        ),
        subtitle: Text(
          '${DateFormat('MMM d, y').format(rx.prescribedDate)}  ·  ${rx.diagnosis}',
          style: const TextStyle(fontSize: 11, color: _T.textMid),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          const Divider(color: _T.divider),
          const SizedBox(height: 8),
          ...rx.medicines.map((med) => Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _T.successL,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.medication_liquid_outlined,
                    size: 14, color: _T.success),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${med.name}  —  ${med.dosage}',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _T.textDark),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 4 — Documents
  // ═══════════════════════════════════════════════════════════
  Widget _tabDocuments() {
    final types = [
      {'label': 'Lab Reports',   'icon': Icons.biotech_outlined,           'color': _T.accent},
      {'label': 'X-Rays',        'icon': Icons.document_scanner_outlined,  'color': _T.purple},
      {'label': 'Prescriptions', 'icon': Icons.medication_outlined,        'color': _T.success},
      {'label': 'Insurance',     'icon': Icons.health_and_safety_outlined, 'color': _T.warn},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader('Upload Documents',
                    Icons.upload_file_outlined, _T.primary),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 2.4,
                  ),
                  itemCount: types.length,
                  itemBuilder: (_, i) {
                    final t = types[i];
                    final color = t['color'] as Color;
                    return GestureDetector(
                      onTap: () {},
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: color.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            Icon(t['icon'] as IconData,
                                color: color, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                t['label'] as String,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: color),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader('Uploaded Documents',
                    Icons.folder_outlined, _T.primary),
                const SizedBox(height: 12),
                ...List.generate(
                    3,
                        (i) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _T.bg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _T.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(
                              color: _T.dangerL,
                              borderRadius:
                              BorderRadius.circular(8),
                            ),
                            child: const Icon(
                                Icons.picture_as_pdf_rounded,
                                color: _T.danger, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text('Document ${i + 1}.pdf',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: _T.textDark)),
                                Text(
                                  DateFormat('MMM d, y')
                                      .format(DateTime.now()),
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: _T.textMid),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _iconCircleBtn(Icons.download_rounded,
                                  _T.accent, () {}),
                              const SizedBox(width: 6),
                              _iconCircleBtn(Icons.delete_outline_rounded,
                                  _T.danger, () {}),
                            ],
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Shared Widgets ─────────────────────────────────────────
  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _T.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _T.border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: child,
    );
  }

  Widget _cardHeader(String title, IconData icon, Color color,
      {Widget? trailing}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _T.textDark)),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _verifiedBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _T.successL,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, size: 12, color: _T.success),
          SizedBox(width: 4),
          Text('Verified',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _T.success)),
        ],
      ),
    );
  }

  Widget _addBtn(VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: _T.primaryL,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.add_rounded, color: _T.primary, size: 16),
      ),
    );
  }

  Widget _iconCircleBtn(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30, height: 30,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 14),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    color: _T.textMid,
                    fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _T.textDark)),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, IconData icon,
      {TextInputType? keyboard, int maxLines = 1}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 13, color: _T.textDark),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
        const TextStyle(fontSize: 13, color: _T.textMid),
        prefixIcon:
        Icon(icon, size: 18, color: _T.textMid),
        filled: true,
        fillColor: _T.bg,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _T.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _T.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
          const BorderSide(color: _T.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _settingsRow(
      IconData icon, String title, Color color, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 34, height: 34,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 16),
      ),
      title: Text(title,
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w500, color: _T.textDark)),
      trailing: const Icon(Icons.chevron_right_rounded,
          size: 18, color: _T.textLight),
    );
  }

  Widget _divider() =>
      const Divider(color: _T.divider, height: 1, indent: 46);

  Widget _emptyState(IconData icon, String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: _T.border,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, size: 32, color: _T.textLight),
          ),
          const SizedBox(height: 14),
          Text(msg,
              style: const TextStyle(fontSize: 14, color: _T.textMid)),
        ],
      ),
    );
  }

  // ─── Helpers ────────────────────────────────────────────────
  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'scheduled':  return _T.accent;
      case 'completed':  return _T.success;
      case 'cancelled':  return _T.danger;
      case 'confirmed':  return _T.teal;
      default:           return _T.textMid;
    }
  }

  IconData _statusIcon(String s) {
    switch (s.toLowerCase()) {
      case 'scheduled':  return Icons.schedule_rounded;
      case 'completed':  return Icons.check_circle_rounded;
      case 'cancelled':  return Icons.cancel_rounded;
      case 'confirmed':  return Icons.verified_rounded;
      default:           return Icons.circle_outlined;
    }
  }

  Future<void> _pickImage() async {
    final img = await _picker.pickImage(source: ImageSource.gallery);
    if (img != null) setState(() => _imageFile = File(img.path));
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    try {
      String? url = _patient!.profileImageUrl;
      if (_imageFile != null) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('profile_images/${_patient!.id}.jpg');
        await ref.putFile(_imageFile!);
        url = await ref.getDownloadURL();
      }
      final updated = Patient(
        id: _patient!.id,
        firstName: _firstNameCtrl.text,
        lastName: _lastNameCtrl.text,
        email: _patient!.email,
        phone: _phoneCtrl.text,
        dateOfBirth: _patient!.dateOfBirth,
        gender: _patient!.gender,
        bloodGroup: _bloodGroup,
        address: _addressCtrl.text,
        allergies: _allergies,
        chronicConditions: _chronicConditions,
        emergencyContact: _emergencyCtrl.text,
        registrationDate: _patient!.registrationDate,
        profileImageUrl: url,
      );
      await _db.updatePatient(updated);
      setState(() { _patient = updated; _isEditing = false; });
      _snack('Profile updated successfully', _T.success);
    } catch (e) {
      _snack('Error: $e', _T.danger);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  void _showChangePasswordDialog() {
    final curCtrl  = TextEditingController();
    final newCtrl  = TextEditingController();
    final confCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Change Password',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _T.textDark)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field('Current Password', curCtrl, Icons.lock_outline_rounded),
            const SizedBox(height: 10),
            _field('New Password', newCtrl, Icons.lock_reset_outlined),
            const SizedBox(height: 10),
            _field('Confirm Password', confCtrl, Icons.lock_outline_rounded),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: _T.textMid)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (newCtrl.text != confCtrl.text) {
                _snack('Passwords do not match', _T.danger);
                return;
              }
              try {
                await context
                    .read<AuthService>()
                    .updatePassword(newCtrl.text);
                Navigator.pop(context);
                _snack('Password updated', _T.success);
              } catch (e) {
                _snack('Error: $e', _T.danger);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _T.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _addItemDialog(
      String title, TextEditingController ctrl, Function(String) onAdd) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _T.textDark)),
        content: _field('Enter value', ctrl, Icons.add_circle_outline_rounded),
        actions: [
          TextButton(
            onPressed: () {
              ctrl.clear();
              Navigator.pop(context);
            },
            child: const Text('Cancel',
                style: TextStyle(color: _T.textMid)),
          ),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.isNotEmpty) {
                onAdd(ctrl.text);
                ctrl.clear();
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _T.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
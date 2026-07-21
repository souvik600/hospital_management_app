import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:hospital_management_app/services/auth_service.dart';
import 'package:intl/intl.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _pageController = PageController();
  int _currentPage = 0;
  bool _isLoading = false;
  String _userType = 'patient';

  // Common fields
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  // Patient specific
  final _addressController = TextEditingController();
  final _emergencyContactController = TextEditingController();
  DateTime? _dateOfBirth;
  String _gender = 'Male';
  String _bloodGroup = 'A+';
  final List<String> _allergies = [];
  final List<String> _chronicConditions = [];
  final _allergyController = TextEditingController();
  final _conditionController = TextEditingController();

  // Doctor specific
  final _specializationController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _experienceController = TextEditingController();
  final _consultationFeeController = TextEditingController();
  String _startTime = '09:00';
  String _endTime = '17:00';
  final List<String> _availableDays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'
  ];

  // Admin specific
  final _adminCodeController = TextEditingController();
  final _departmentController = TextEditingController();

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  final List<String> _bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];
  final List<String> _specializations = [
    'General Physician', 'Cardiologist', 'Dermatologist', 'Neurologist',
    'Orthopedic', 'Pediatrician', 'Psychiatrist', 'Surgeon',
  ];

  int get _totalPages {
    if (_userType == 'patient') return 3;
    if (_userType == 'doctor') return 4;
    return 2;
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emergencyContactController.dispose();
    _allergyController.dispose();
    _conditionController.dispose();
    _specializationController.dispose();
    _qualificationController.dispose();
    _licenseNumberController.dispose();
    _experienceController.dispose();
    _consultationFeeController.dispose();
    _adminCodeController.dispose();
    _departmentController.dispose();
    super.dispose();
  }

  void _nextPage() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
    );
  }

  void _prevPage() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Stack(
        children: [
          // Top gradient
          Container(
            height: 160,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A3D6B), Color(0xFF2E5C8A)],
              ),
            ),
          ),

          // Decorative circles
          Positioned(
            top: -30,
            right: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),

          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Column(
                children: [
                  // Custom App Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (_currentPage > 0) {
                              _prevPage();
                            } else {
                              Navigator.pop(context);
                            }
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.arrow_back_rounded,
                                color: Colors.white, size: 20),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Create Account',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Step ${_currentPage + 1} of $_totalPages',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Progress bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: List.generate(_totalPages, (index) {
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: 4,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: index <= _currentPage
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Page content
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                      ),
                      child: PageView(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        onPageChanged: (page) =>
                            setState(() => _currentPage = page),
                        children: _buildPages(),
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

  List<Widget> _buildPages() {
    List<Widget> pages = [
      _buildUserTypeSelection(),
      _buildBasicInfoPage(),
    ];
    if (_userType == 'patient') {
      pages.add(_buildPatientInfoPage());
    } else if (_userType == 'doctor') {
      pages.addAll([
        _buildDoctorProfessionalPage(),
        _buildDoctorSchedulePage(),
      ]);
    }
    return pages;
  }

  // ─── PAGE 1: User Type ───────────────────────────────────────────────────────

  Widget _buildUserTypeSelection() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Who are you?',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A2E),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Select your account type to get started',
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),

          _buildUserTypeCard(
            'patient',
            'Patient',
            'Book appointments and manage health records',
            Icons.person_rounded,
            const Color(0xFF4A90E2),
          ),
          const SizedBox(height: 12),
          _buildUserTypeCard(
            'doctor',
            'Doctor',
            'Manage appointments and prescriptions',
            Icons.medical_services_rounded,
            const Color(0xFF26A69A),
          ),
          const SizedBox(height: 12),
          _buildUserTypeCard(
            'admin',
            'Administrator',
            'Manage hospital operations and billing',
            Icons.admin_panel_settings_rounded,
            const Color(0xFF9C27B0),
          ),

          const SizedBox(height: 28),

          _buildPrimaryButton('Continue', Icons.arrow_forward_rounded, _nextPage),
        ],
      ),
    );
  }

  Widget _buildUserTypeCard(String value, String title, String subtitle,
      IconData icon, Color color) {
    final isSelected = _userType == value;
    return GestureDetector(
      onTap: () => setState(() => _userType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isSelected ? color.withValues(alpha: 0.08) : Colors.white,
          border: Border.all(
            color: isSelected ? color : Colors.grey[200]!,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: color.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ]
              : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? color : const Color(0xFF1A1A2E),
                      )),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500])),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? color : Colors.transparent,
                border: Border.all(
                  color: isSelected ? color : Colors.grey[300]!,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  // ─── PAGE 2: Basic Info ──────────────────────────────────────────────────────

  Widget _buildBasicInfoPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _currentPage == 1 ? _formKey : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Basic Information', 'Enter your personal details'),
            const SizedBox(height: 20),

            // Name row
            Row(
              children: [
                Expanded(
                  child: _buildFormField(
                    controller: _firstNameController,
                    label: 'First Name',
                    icon: Icons.person_outline_rounded,
                    textCapitalization: TextCapitalization.words,
                    validator: (v) =>
                    (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildFormField(
                    controller: _lastNameController,
                    label: 'Last Name',
                    icon: Icons.person_outline_rounded,
                    textCapitalization: TextCapitalization.words,
                    validator: (v) =>
                    (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _buildFormField(
              controller: _emailController,
              label: 'Email Address',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Please enter your email';
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v))
                  return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 14),

            _buildFormField(
              controller: _phoneController,
              label: 'Phone Number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              prefixText: '+88 ',
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              validator: (v) {
                if (v == null || v.isEmpty) return 'Please enter phone number';
                if (v.length != 11) return 'Enter valid 11-digit number';
                return null;
              },
            ),
            const SizedBox(height: 14),

            _buildFormField(
              controller: _passwordController,
              label: 'Password',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              helperText: 'At least 6 characters',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.grey[400],
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Please enter password';
                if (v.length < 6) return 'Minimum 6 characters';
                return null;
              },
            ),
            const SizedBox(height: 14),

            _buildFormField(
              controller: _confirmPasswordController,
              label: 'Confirm Password',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscureConfirm,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.grey[400],
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Please confirm password';
                if (v != _passwordController.text) return 'Passwords do not match';
                return null;
              },
            ),

            if (_userType == 'admin') ...[
              const SizedBox(height: 14),
              _buildFormField(
                controller: _adminCodeController,
                label: 'Admin Access Code',
                icon: Icons.security_rounded,
                obscureText: true,
                helperText: 'Provided by the hospital administration',
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Please enter access code';
                  if (v != 'ADMIN1234') return 'Invalid admin access code';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              _buildFormField(
                controller: _departmentController,
                label: 'Department',
                icon: Icons.business_rounded,
                validator: (v) =>
                (v == null || v.isEmpty) ? 'Please enter department' : null,
              ),
            ],

            const SizedBox(height: 24),

            _buildNavButtons(
              onNext: () {
                if (_formKey.currentState!.validate()) {
                  if (_userType == 'admin') {
                    _register();
                  } else {
                    _nextPage();
                  }
                }
              },
              nextLabel: _userType == 'admin' ? 'Register' : 'Next',
              showPrev: true,
              onPrev: _prevPage,
            ),
          ],
        ),
      ),
    );
  }

  // ─── PAGE 3 (Patient): Medical Info ──────────────────────────────────────────

  Widget _buildPatientInfoPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _currentPage == 2 ? _formKey : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Medical Information', 'Your health details for better care'),
            const SizedBox(height: 20),

            // Date of Birth
            _buildTapField(
              label: 'Date of Birth',
              icon: Icons.calendar_today_rounded,
              value: _dateOfBirth != null
                  ? DateFormat('MMMM d, y').format(_dateOfBirth!)
                  : null,
              placeholder: 'Select your date of birth',
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                  builder: (context, child) => Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: Color(0xFF2E5C8A),
                      ),
                    ),
                    child: child!,
                  ),
                );
                if (date != null) setState(() => _dateOfBirth = date);
              },
            ),
            const SizedBox(height: 14),

            // Gender & Blood Group row
            Row(
              children: [
                Expanded(child: _buildDropdown(
                  label: 'Gender',
                  icon: Icons.wc_rounded,
                  value: _gender,
                  items: ['Male', 'Female', 'Other'],
                  onChanged: (v) => setState(() => _gender = v!),
                )),
                const SizedBox(width: 12),
                Expanded(child: _buildDropdown(
                  label: 'Blood Group',
                  icon: Icons.bloodtype_rounded,
                  value: _bloodGroup,
                  items: _bloodGroups,
                  onChanged: (v) => setState(() => _bloodGroup = v!),
                )),
              ],
            ),
            const SizedBox(height: 14),

            _buildFormField(
              controller: _addressController,
              label: 'Address',
              icon: Icons.location_on_outlined,
              maxLines: 2,
              validator: (v) =>
              (v == null || v.isEmpty) ? 'Please enter address' : null,
            ),
            const SizedBox(height: 14),

            _buildFormField(
              controller: _emergencyContactController,
              label: 'Emergency Contact',
              icon: Icons.emergency_outlined,
              keyboardType: TextInputType.phone,
              helperText: 'Phone of emergency contact person',
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              validator: (v) =>
              (v == null || v.isEmpty) ? 'Please enter emergency contact' : null,
            ),
            const SizedBox(height: 14),

            // Allergies
            _buildChipInput(
              controller: _allergyController,
              label: 'Allergies',
              icon: Icons.warning_amber_rounded,
              hint: 'Add allergy (optional)',
              chips: _allergies,
              color: const Color(0xFFF44336),
              onAdd: () {
                if (_allergyController.text.isNotEmpty) {
                  setState(() {
                    _allergies.add(_allergyController.text.trim());
                    _allergyController.clear();
                  });
                }
              },
              onRemove: (item) => setState(() => _allergies.remove(item)),
            ),
            const SizedBox(height: 14),

            // Chronic Conditions
            _buildChipInput(
              controller: _conditionController,
              label: 'Chronic Conditions',
              icon: Icons.medical_services_outlined,
              hint: 'Add condition (optional)',
              chips: _chronicConditions,
              color: const Color(0xFFFF9800),
              onAdd: () {
                if (_conditionController.text.isNotEmpty) {
                  setState(() {
                    _chronicConditions.add(_conditionController.text.trim());
                    _conditionController.clear();
                  });
                }
              },
              onRemove: (item) =>
                  setState(() => _chronicConditions.remove(item)),
            ),

            const SizedBox(height: 24),

            _buildNavButtons(
              onNext: () {
                if (_dateOfBirth == null) {
                  _showSnack('Please select your date of birth', isError: true);
                  return;
                }
                if (_formKey.currentState!.validate()) _register();
              },
              nextLabel: 'Register',
              showPrev: true,
              onPrev: _prevPage,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }

  // ─── PAGE 3 (Doctor): Professional Info ──────────────────────────────────────

  Widget _buildDoctorProfessionalPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _currentPage == 2 ? _formKey : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Professional Information', 'Your medical credentials'),
            const SizedBox(height: 20),

            _buildDropdown(
              label: 'Specialization',
              icon: Icons.medical_services_rounded,
              value: _specializationController.text.isEmpty
                  ? null
                  : _specializationController.text,
              items: _specializations,
              onChanged: (v) => setState(() => _specializationController.text = v!),
              validator: (v) =>
              (v == null || v.isEmpty) ? 'Please select specialization' : null,
            ),
            const SizedBox(height: 14),

            _buildFormField(
              controller: _qualificationController,
              label: 'Qualification',
              icon: Icons.school_rounded,
              helperText: 'e.g., MBBS, FCPS, MS',
              validator: (v) =>
              (v == null || v.isEmpty) ? 'Please enter qualification' : null,
            ),
            const SizedBox(height: 14),

            _buildFormField(
              controller: _licenseNumberController,
              label: 'Medical License Number',
              icon: Icons.badge_rounded,
              validator: (v) =>
              (v == null || v.isEmpty) ? 'Please enter license number' : null,
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _buildFormField(
                    controller: _experienceController,
                    label: 'Experience (yrs)',
                    icon: Icons.work_history_rounded,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) =>
                    (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildFormField(
                    controller: _consultationFeeController,
                    label: 'Consult Fee (৳)',
                    icon: Icons.payments_outlined,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) =>
                    (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            _buildNavButtons(
              onNext: () {
                if (_formKey.currentState!.validate()) _nextPage();
              },
              nextLabel: 'Next',
              showPrev: true,
              onPrev: _prevPage,
            ),
          ],
        ),
      ),
    );
  }

  // ─── PAGE 4 (Doctor): Schedule ────────────────────────────────────────────────

  Widget _buildDoctorSchedulePage() {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Schedule Settings', 'Set your availability'),
          const SizedBox(height: 20),

          // Available Days
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Available Days',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: days.map((day) {
                    final isSelected = _availableDays.contains(day);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _availableDays.remove(day);
                          } else {
                            _availableDays.add(day);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF2E5C8A)
                              : const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF2E5C8A)
                                : Colors.grey[300]!,
                          ),
                        ),
                        child: Text(
                          day.substring(0, 3),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : Colors.grey[600],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Working Hours
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Working Hours',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildTapField(
                        label: 'Start Time',
                        icon: Icons.schedule_rounded,
                        value: _startTime,
                        onTap: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                            builder: (context, child) => Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Color(0xFF2E5C8A),
                                ),
                              ),
                              child: child!,
                            ),
                          );
                          if (time != null) {
                            setState(() {
                              _startTime =
                              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTapField(
                        label: 'End Time',
                        icon: Icons.schedule_rounded,
                        value: _endTime,
                        onTap: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                            builder: (context, child) => Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Color(0xFF2E5C8A),
                                ),
                              ),
                              child: child!,
                            ),
                          );
                          if (time != null) {
                            setState(() {
                              _endTime =
                              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          _buildNavButtons(
            onNext: () {
              if (_availableDays.isEmpty) {
                _showSnack('Select at least one available day', isError: true);
                return;
              }
              _register();
            },
            nextLabel: 'Register',
            showPrev: true,
            onPrev: _prevPage,
            isLoading: _isLoading,
          ),
        ],
      ),
    );
  }

  // ─── Registration Logic ───────────────────────────────────────────────────────

  Future<void> _register() async {
    setState(() => _isLoading = true);
    try {
      final authService = context.read<AuthService>();
      final isRegistered =
      await authService.isEmailRegistered(_emailController.text.trim());
      if (isRegistered) {
        throw 'This email is already registered. Please sign in or use a different email.';
      }

      final userData = _buildUserData();
      final result = await authService.registerWithEmailPassword(
        _emailController.text.trim(),
        _passwordController.text.trim(),
        _userType,
        userData,
      );

      if (!result.success) throw result.error ?? 'Registration failed';
      if (mounted) await _showSuccessDialog();
    } catch (e) {
      if (mounted) _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, dynamic> _buildUserData() {
    final fullName =
        '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}';
    final baseData = {
      'name': fullName,
      'firstName': _firstNameController.text.trim(),
      'lastName': _lastNameController.text.trim(),
      'email': _emailController.text.trim().toLowerCase(),
      'phone': _phoneController.text.trim(),
      'userType': _userType,
      'isActive': true,
      'registeredAt': DateTime.now().toIso8601String(),
    };

    switch (_userType) {
      case 'patient':
        if (_dateOfBirth == null) throw 'Date of birth is required';
        return {
          ...baseData,
          'dateOfBirth': _dateOfBirth!.toIso8601String(),
          'age': DateTime.now().year - _dateOfBirth!.year,
          'gender': _gender,
          'bloodGroup': _bloodGroup,
          'address': _addressController.text.trim(),
          'emergencyContact': _emergencyContactController.text.trim(),
          'allergies': _allergies,
          'chronicConditions': _chronicConditions,
          'medicalHistory': [],
          'appointments': [],
        };
      case 'doctor':
        return {
          ...baseData,
          'specialization': _specializationController.text.trim(),
          'qualification': _qualificationController.text.trim(),
          'licenseNumber': _licenseNumberController.text.trim(),
          'experience': int.tryParse(_experienceController.text) ?? 0,
          'consultationFee':
          double.tryParse(_consultationFeeController.text) ?? 0.0,
          'rating': 0.0,
          'totalRatings': 0,
          'availability': {
            'days': _availableDays,
            'startTime': _startTime,
            'endTime': _endTime,
          },
          'appointments': [],
          'patients': [],
        };
      case 'admin':
        return {
          ...baseData,
          'department': _departmentController.text.trim(),
          'role': 'admin',
          'permissions': ['read', 'write', 'delete'],
          'lastLogin': DateTime.now().toIso8601String(),
        };
      default:
        throw 'Invalid user type';
    }
  }

  Future<void> _showSuccessDialog() async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF4CAF50), size: 40),
            ),
            const SizedBox(height: 16),
            const Text(
              'Account Created!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your ${_userType} account has been created successfully. You can now sign in.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E5C8A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Text('Go to Login',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle,
              color: Colors.white,
              size: 18,
            ),            const SizedBox(width: 10),
            Expanded(
                child: Text(message,
                    style: const TextStyle(fontWeight: FontWeight.w500))),
          ],
        ),
        backgroundColor:
        isError ? const Color(0xFFE53935) : const Color(0xFF4CAF50),
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // ─── Reusable Widgets ─────────────────────────────────────────────────────────

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A2E),
              letterSpacing: -0.5,
            )),
        const SizedBox(height: 4),
        Text(subtitle,
            style: TextStyle(fontSize: 13, color: Colors.grey[500])),
      ],
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool obscureText = false,
    String? helperText,
    String? prefixText,
    Widget? suffixIcon,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      obscureText: obscureText,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
        prefixIcon: Icon(icon, color: Colors.grey[400], size: 20),
        prefixText: prefixText,
        suffixIcon: suffixIcon,
        helperText: helperText,
        helperStyle: TextStyle(color: Colors.grey[400], fontSize: 11),
        border:
        OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: Color(0xFF2E5C8A), width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE53935)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: Color(0xFFE53935), width: 1.8),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      validator: validator,
    );
  }

  Widget _buildDropdown({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
        prefixIcon: Icon(icon, color: Colors.grey[400], size: 20),
        border:
        OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: Color(0xFF2E5C8A), width: 1.8),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: onChanged,
      validator: validator,
    );
  }

  Widget _buildTapField({
    required String label,
    required IconData icon,
    String? value,
    String? placeholder,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.grey[400], size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          color: Colors.grey[500], fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(
                    value ?? placeholder ?? '',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: value != null
                          ? const Color(0xFF1A1A2E)
                          : Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: Colors.grey[400], size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildChipInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required List<String> chips,
    required Color color,
    required VoidCallback onAdd,
    required Function(String) onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  labelText: hint,
                  labelStyle:
                  TextStyle(color: Colors.grey[500], fontSize: 13),
                  prefixIcon:
                  Icon(icon, color: Colors.grey[400], size: 20),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[200]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF2E5C8A), width: 1.8),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onAdd,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFF2E5C8A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.add_rounded,
                    color: Colors.white, size: 22),
              ),
            ),
          ],
        ),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: chips.map((chip) {
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(chip,
                        style: TextStyle(
                            fontSize: 12,
                            color: color,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => onRemove(chip),
                      child: Icon(Icons.close_rounded,
                          size: 14, color: color),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildPrimaryButton(String label, IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2E5C8A),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            Icon(icon, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButtons({
    required VoidCallback onNext,
    required String nextLabel,
    bool showPrev = false,
    VoidCallback? onPrev,
    bool isLoading = false,
  }) {
    return Row(
      children: [
        if (showPrev && onPrev != null) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: onPrev,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: Colors.grey[300]!),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Previous',
                  style: TextStyle(
                      color: Colors.grey, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: isLoading ? null : onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E5C8A),
              foregroundColor: Colors.white,
              disabledBackgroundColor:
              const Color(0xFF2E5C8A).withValues(alpha: 0.6),
              padding: const EdgeInsets.symmetric(vertical: 14),
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            child: isLoading
                ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white))
                : Text(nextLabel,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 15)),
          ),
        ),
      ],
    );
  }
}
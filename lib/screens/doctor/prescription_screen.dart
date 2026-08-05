import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hospital_management_app/models/appointment.dart';
import 'package:hospital_management_app/models/patient.dart';
import 'package:hospital_management_app/models/prescription.dart';
import 'package:hospital_management_app/models/billing.dart';
import 'package:hospital_management_app/models/doctor.dart';
import 'package:hospital_management_app/services/database_service.dart';
import 'package:hospital_management_app/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:typed_data';

class PrescriptionScreen extends StatefulWidget {
  final Appointment appointment;
  final Patient patient;

  const PrescriptionScreen({
    Key? key,
    required this.appointment,
    required this.patient,
  }) : super(key: key);

  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _diagnosisController = TextEditingController();
  final _vitalBPController = TextEditingController();
  final _vitalPulseController = TextEditingController();
  final _vitalTempController = TextEditingController();
  final _vitalWeightController = TextEditingController();
  final _symptomsController = TextEditingController();
  final _additionalNotesController = TextEditingController();
  final _followUpDaysController = TextEditingController();

  // Medicine Controllers
  final List<MedicineEntry> _medicines = [];

  // Lab Tests
  final List<String> _recommendedTests = [];
  final _testController = TextEditingController();

  bool _isLoading = false;
  Doctor? _doctor;

  @override
  void initState() {
    super.initState();
    _loadDoctorInfo();
    _addMedicineEntry();
  }

  Future<void> _loadDoctorInfo() async {
    final authService = context.read<AuthService>();
    final doctorId = authService.currentUser?.uid;
    if (doctorId != null) {
      _doctor = await _databaseService.getDoctor(doctorId);
      setState(() {});
    }
  }

  void _addMedicineEntry() {
    setState(() {
      _medicines.add(MedicineEntry());
    });
  }

  void _removeMedicineEntry(int index) {
    setState(() {
      _medicines[index].dispose();
      _medicines.removeAt(index);
    });
  }

  @override
  void dispose() {
    _diagnosisController.dispose();
    _vitalBPController.dispose();
    _vitalPulseController.dispose();
    _vitalTempController.dispose();
    _vitalWeightController.dispose();
    _symptomsController.dispose();
    _additionalNotesController.dispose();
    _followUpDaysController.dispose();
    _testController.dispose();
    for (var medicine in _medicines) {
      medicine.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: _buildAppBar(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Patient Information Card
              _buildPatientInfoCard(),
              const SizedBox(height: 20),

              // Vital Signs Card
              _buildVitalSignsCard(),
              const SizedBox(height: 20),

              // Symptoms & Diagnosis Card
              _buildDiagnosisCard(),
              const SizedBox(height: 20),

              // Medicines Card
              _buildMedicinesCard(),
              const SizedBox(height: 20),

              // Lab Tests Card
              _buildLabTestsCard(),
              const SizedBox(height: 20),

              // Additional Notes & Follow-up
              _buildAdditionalInfoCard(),
              const SizedBox(height: 28),

              // Action Buttons
              _buildActionButtons(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== APP BAR ====================
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: const Color(0xFF00897B),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'E-Prescription',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
      actions: [
        Tooltip(
          message: 'Generate PDF',
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
              onPressed: _generatePDF,
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: Colors.white.withOpacity(0.1),
          height: 1,
        ),
      ),
    );
  }

  // ==================== PATIENT INFO CARD ====================
  Widget _buildPatientInfoCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF00897B).withOpacity(0.08),
            const Color(0xFF26A69A).withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF00897B).withOpacity(0.2),
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Patient Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00695C),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF00897B),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'ID: ${widget.patient.id.substring(0, 8)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoRow('Name', widget.patient.fullName, Icons.person_outline),
          _buildInfoRow('Age', '${widget.patient.age} years', Icons.cake_outlined),
          _buildInfoRow('Gender', widget.patient.gender, Icons.wc_outlined),
          _buildInfoRow('Blood Group', widget.patient.bloodGroup, Icons.bloodtype_outlined),
          _buildInfoRow('Phone', widget.patient.phone, Icons.phone_outlined),
          if (widget.patient.allergies.isNotEmpty)
            _buildInfoRow(
              'Allergies',
              widget.patient.allergies.join(', '),
              Icons.warning_outlined,
              isHighlight: true,
            ),
          if (widget.patient.chronicConditions.isNotEmpty)
            _buildInfoRow(
              'Chronic Conditions',
              widget.patient.chronicConditions.join(', '),
              Icons.local_hospital_outlined,
              isHighlight: true,
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: Colors.blue[700],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Reason: ${widget.appointment.reason}',
                    style: TextStyle(
                      color: Colors.blue[700],
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== VITAL SIGNS CARD ====================
  Widget _buildVitalSignsCard() {
    return _buildSectionCard(
      title: 'Vital Signs',
      icon: Icons.favorite_outline,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildVitalField(
                  label: 'Blood Pressure',
                  controller: _vitalBPController,
                  hint: '120/80',
                  suffix: 'mmHg',
                  icon: Icons.favorite,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildVitalField(
                  label: 'Pulse',
                  controller: _vitalPulseController,
                  hint: '72',
                  suffix: 'bpm',
                  icon: Icons.heart_broken_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildVitalField(
                  label: 'Temperature',
                  controller: _vitalTempController,
                  hint: '98.6',
                  suffix: '°F',
                  icon: Icons.thermostat_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildVitalField(
                  label: 'Weight',
                  controller: _vitalWeightController,
                  hint: '70',
                  suffix: 'kg',
                  icon: Icons.scale_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVitalField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required String suffix,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9/.]')),
      ],
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF00897B)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF00897B), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  // ==================== DIAGNOSIS CARD ====================
  Widget _buildDiagnosisCard() {
    return _buildSectionCard(
      title: 'Symptoms & Diagnosis',
      icon: Icons.monitor_heart_outlined,
      child: Column(
        children: [
          TextFormField(
            controller: _symptomsController,
            maxLines: 3,
            decoration: _buildInputDecoration(
              label: 'Symptoms',
              hint: 'Enter patient symptoms...',
              icon: Icons.medical_information_outlined,
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter symptoms';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _diagnosisController,
            maxLines: 2,
            decoration: _buildInputDecoration(
              label: 'Diagnosis *',
              hint: 'Enter diagnosis...',
              icon: Icons.assessment_outlined,
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter diagnosis';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  // ==================== MEDICINES CARD ====================
  Widget _buildMedicinesCard() {
    return _buildSectionCard(
      title: 'Prescription',
      icon: Icons.medication_outlined,
      child: Column(
        children: [
          if (_medicines.isEmpty)
            _buildEmptyState('No medicines added', Icons.medication_outlined)
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _medicines.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                return _buildMedicineEntry(index, _medicines[index]);
              },
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _addMedicineEntry,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00897B),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'Add Medicine',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicineEntry(int index, MedicineEntry medicine) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8F5E9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF00897B).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Medicine ${index + 1}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF00695C),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                onPressed: () => _removeMedicineEntry(index),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Medicine Name
          TextFormField(
            controller: medicine.nameController,
            decoration: _buildInputDecoration(
              label: 'Medicine Name *',
              hint: 'e.g., Paracetamol',
              icon: Icons.medication,
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter medicine name';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          // Dosage and Frequency
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: medicine.dosageController,
                  decoration: _buildInputDecoration(
                    label: 'Dosage *',
                    hint: 'e.g., 500mg',
                    icon: Icons.opacity,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter dosage';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: medicine.frequency,
                  decoration: _buildInputDecoration(
                    label: 'Frequency *',
                    icon: Icons.schedule,
                  ),
                  isExpanded: true,
                  items: [
                    'Once daily',
                    'Twice daily',
                    'Thrice daily',
                    'Four times daily',
                    'Every 4 hours',
                    'Every 6 hours',
                    'Every 8 hours',
                    'Every 12 hours',
                    'As needed',
                  ].map((freq) {
                    return DropdownMenuItem(
                      value: freq,
                      child: Text(freq, style: const TextStyle(fontSize: 13)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        medicine.frequency = value;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Duration and Timing
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: medicine.durationController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _buildInputDecoration(
                    label: 'Duration (days) *',
                    hint: 'e.g., 7',
                    icon: Icons.calendar_today,
                    suffix: 'days',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter duration';
                    }
                    if (int.tryParse(value) == null || int.parse(value) <= 0) {
                      return 'Invalid';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: medicine.timing,
                  decoration: _buildInputDecoration(
                    label: 'Timing',
                    icon: Icons.restaurant,
                  ),
                  isExpanded: true,
                  items: [
                    'Before Food',
                    'After Food',
                    'With Food',
                    'Empty Stomach',
                    'Anytime',
                  ].map((time) {
                    return DropdownMenuItem(
                      value: time,
                      child: Text(time, style: const TextStyle(fontSize: 13)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        medicine.timing = value;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Special Instructions
          TextFormField(
            controller: medicine.instructionsController,
            maxLines: 2,
            minLines: 1,
            decoration: _buildInputDecoration(
              label: 'Special Instructions (Optional)',
              hint: 'e.g., Take with plenty of water',
              icon: Icons.info_outline,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== LAB TESTS CARD ====================
  Widget _buildLabTestsCard() {
    return _buildSectionCard(
      title: 'Recommended Lab Tests',
      icon: Icons.science_outlined,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _testController,
                  decoration: _buildInputDecoration(
                    label: 'Add Lab Test',
                    hint: 'e.g., Complete Blood Count',
                    icon: Icons.search,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF00897B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: () {
                    if (_testController.text.isNotEmpty) {
                      setState(() {
                        _recommendedTests.add(_testController.text);
                        _testController.clear();
                      });
                    }
                  },
                  icon: const Icon(Icons.add_circle, color: Colors.white),
                ),
              ),
            ],
          ),
          if (_recommendedTests.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _recommendedTests.map((test) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00897B).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF00897B).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        test,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF00695C),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _recommendedTests.remove(test);
                          });
                        },
                        child: const Icon(Icons.close, size: 16, color: Color(0xFF00695C)),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          const Text(
            'Quick Add:',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              'CBC',
              'Blood Sugar',
              'Urine Test',
              'X-Ray',
              'ECG',
              'Lipid Profile',
              'Thyroid Test',
            ].map((test) {
              return ActionChip(
                label: Text(
                  test,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF00897B)),
                labelStyle: const TextStyle(color: Color(0xFF00897B)),
                onPressed: () {
                  if (!_recommendedTests.contains(test)) {
                    setState(() {
                      _recommendedTests.add(test);
                    });
                  }
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ==================== ADDITIONAL INFO CARD ====================
  Widget _buildAdditionalInfoCard() {
    return _buildSectionCard(
      title: 'Additional Information',
      icon: Icons.note_outlined,
      child: Column(
        children: [
          TextFormField(
            controller: _additionalNotesController,
            maxLines: 3,
            decoration: _buildInputDecoration(
              label: 'Additional Notes / Advice',
              hint: 'Any additional instructions or lifestyle advice...',
              icon: Icons.edit_note_outlined,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _followUpDaysController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _buildInputDecoration(
              label: 'Follow-up After (days)',
              hint: 'e.g., 7',
              icon: Icons.calendar_today,
              helperText: 'Leave empty if no follow-up needed',
            ),
          ),
        ],
      ),
    );
  }

  // ==================== ACTION BUTTONS ====================
  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
            label: const Text('Cancel'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isLoading ? null : _savePrescription,
            icon: _isLoading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
                : const Icon(Icons.check_circle_outline_rounded),
            label: Text(_isLoading ? 'Saving...' : 'Save Prescription'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00897B),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              disabledBackgroundColor: Colors.grey[300],
            ),
          ),
        ),
      ],
    );
  }

  // ==================== HELPER WIDGETS ====================

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF00897B).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: const Color(0xFF00695C)),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00695C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String label,
    String? hint,
    IconData? icon,
    String? suffix,
    String? helperText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      prefixIcon: icon != null
          ? Icon(icon, size: 20, color: const Color(0xFF00897B))
          : null,
      suffixText: suffix,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF00897B), width: 2),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Widget _buildInfoRow(
      String label,
      String value,
      IconData icon, {
        bool isHighlight = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF00897B)),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.grey[600],
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isHighlight ? Colors.red : Colors.grey[800],
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== SAVE & PDF FUNCTIONS ====================

  Future<void> _savePrescription() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_medicines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one medicine'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prescriptionId = const Uuid().v4();
      final medicines = _medicines.map((entry) {
        return Medicine(
          name: entry.nameController.text,
          dosage: entry.dosageController.text,
          frequency: entry.frequency,
          duration: int.parse(entry.durationController.text),
          instructions: entry.instructionsController.text.isNotEmpty
              ? '${entry.timing}. ${entry.instructionsController.text}'
              : entry.timing,
        );
      }).toList();

      final prescription = Prescription(
        id: prescriptionId,
        appointmentId: widget.appointment.id,
        patientId: widget.patient.id,
        doctorId: widget.appointment.doctorId,
        diagnosis: _diagnosisController.text,
        medicines: medicines,
        additionalNotes: _additionalNotesController.text.isNotEmpty
            ? _additionalNotesController.text
            : null,
        prescribedDate: DateTime.now(),
        followUpDate: _followUpDaysController.text.isNotEmpty
            ? DateTime.now()
            .add(Duration(days: int.parse(_followUpDaysController.text)))
            .toIso8601String()
            : null,
      );

      await _databaseService.createPrescription(prescription);

      await _databaseService.updateAppointmentStatus(
        widget.appointment.id,
        'completed',
      );

      await _createBill();

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 64),
          title: const Text(
            'Prescription Saved!',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Would you like to generate a PDF copy?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('No, Go Back'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _generatePDF();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00897B),
              ),
              child: const Text('Generate PDF'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving prescription: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _createBill() async {
    if (_doctor == null) return;

    final billId = const Uuid().v4();
    final items = <BillItem>[];

    if (_medicines.isNotEmpty) {
      items.add(
        BillItem(
          description: 'Medicines',
          amount: 0,
          quantity: _medicines.length,
        ),
      );
    }

    if (_recommendedTests.isNotEmpty) {
      items.add(
        BillItem(
          description: 'Lab Tests',
          amount: 0,
          quantity: _recommendedTests.length,
        ),
      );
    }

    final subtotal = _doctor!.consultationFee +
        items.fold(0.0, (sum, item) => sum + item.total);
    final tax = subtotal * 0.1;
    final totalAmount = subtotal + tax;

    final bill = Billing(
      id: billId,
      patientId: widget.patient.id,
      appointmentId: widget.appointment.id,
      billDate: DateTime.now(),
      consultationFee: _doctor!.consultationFee,
      items: items,
      subtotal: subtotal,
      tax: tax,
      discount: 0,
      totalAmount: totalAmount,
      paymentStatus: 'pending',
    );

    await _databaseService.createBill(bill);
  }

  Future<void> _generatePDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: PdfColors.teal50,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                children: [
                  pw.Text(
                    'HOSPITAL MANAGEMENT SYSTEM',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.teal900,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'E-PRESCRIPTION',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Doctor and Date
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Dr. ${_doctor?.fullName ?? ""}',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(_doctor?.specialization ?? ""),
                    pw.Text('License: ${_doctor?.licenseNumber ?? ""}'),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Date: ${DateFormat('MMM d, y').format(DateTime.now())}',
                    ),
                    pw.Text(
                      'Time: ${DateFormat('HH:mm').format(DateTime.now())}',
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Divider(),
            pw.SizedBox(height: 20),

            // Patient Info
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'PATIENT INFORMATION',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Name: ${widget.patient.fullName}'),
                      pw.Text('Age: ${widget.patient.age} years'),
                    ],
                  ),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Gender: ${widget.patient.gender}'),
                      pw.Text('Blood Group: ${widget.patient.bloodGroup}'),
                    ],
                  ),
                  if (widget.patient.allergies.isNotEmpty)
                    pw.Text(
                      'Allergies: ${widget.patient.allergies.join(', ')}',
                      style: const pw.TextStyle(color: PdfColors.red),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Vital Signs
            if (_vitalBPController.text.isNotEmpty ||
                _vitalPulseController.text.isNotEmpty) ...[
              pw.Text(
                'VITAL SIGNS',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  if (_vitalBPController.text.isNotEmpty)
                    pw.Text('BP: ${_vitalBPController.text} mmHg'),
                  if (_vitalPulseController.text.isNotEmpty)
                    pw.Text('Pulse: ${_vitalPulseController.text} bpm'),
                  if (_vitalTempController.text.isNotEmpty)
                    pw.Text('Temp: ${_vitalTempController.text}°F'),
                  if (_vitalWeightController.text.isNotEmpty)
                    pw.Text('Weight: ${_vitalWeightController.text} kg'),
                ],
              ),
              pw.SizedBox(height: 20),
            ],

            // Diagnosis
            pw.Text(
              'DIAGNOSIS',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 12,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(_diagnosisController.text),
            ),
            pw.SizedBox(height: 20),

            // Prescription
            pw.Text(
              'PRESCRIPTION',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 12,
              ),
            ),
            pw.SizedBox(height: 12),
            ..._medicines.asMap().entries.map((entry) {
              int index = entry.key;
              MedicineEntry medicine = entry.value;
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 12),
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          '${index + 1}. ${medicine.nameController.text}',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(medicine.dosageController.text),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${medicine.frequency} for ${medicine.durationController.text} days',
                    ),
                    if (medicine.instructionsController.text.isNotEmpty)
                      pw.Text(
                        medicine.instructionsController.text,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                  ],
                ),
              );
            }).toList(),

            // Lab Tests
            if (_recommendedTests.isNotEmpty) ...[
              pw.SizedBox(height: 20),
              pw.Text(
                'RECOMMENDED LAB TESTS',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              pw.SizedBox(height: 8),
              ..._recommendedTests.map((test) => pw.Text('• $test')).toList(),
            ],

            // Footer
            pw.SizedBox(height: 40),
            pw.Divider(),
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Doctor\'s Signature',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 20),
                    pw.Container(
                      width: 150,
                      height: 1,
                      color: PdfColors.black,
                    ),
                  ],
                ),
                pw.Text(
                  'Generated on ${DateFormat('MMM d, y HH:mm').format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ],
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name:
      'prescription_${widget.patient.fullName}_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf',
    );
  }
}

// ==================== MEDICINE ENTRY CLASS ====================
class MedicineEntry {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController dosageController = TextEditingController();
  final TextEditingController durationController = TextEditingController();
  final TextEditingController instructionsController = TextEditingController();
  String frequency = 'Twice daily';
  String timing = 'After Food';

  void dispose() {
    nameController.dispose();
    dosageController.dispose();
    durationController.dispose();
    instructionsController.dispose();
  }
}
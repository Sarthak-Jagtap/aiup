import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../../models/case_model.dart';
import '../../../services/api_service.dart';
import '../../case_form/stage_processing_loading_screen.dart';

class InspectionTab extends StatefulWidget {
  final CaseModel caseModel;
  final String activeTab; // "INPUT" or "OUTPUT"
  final VoidCallback onRefresh;

  const InspectionTab({
    Key? key,
    required this.caseModel,
    required this.activeTab,
    required this.onRefresh,
  }) : super(key: key);

  @override
  State<InspectionTab> createState() => _InspectionTabState();
}

class _InspectionTabState extends State<InspectionTab> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  PlatformFile? _selectedReportFile;
  PlatformFile? _selectedImageFile;

  // Controllers
  late TextEditingController _inspectionDateController;
  late TextEditingController _inspectorNameController;
  late TextEditingController _summaryController;
  late TextEditingController _observationsController;
  late TextEditingController _recommendedActionController;

  // Dropdowns
  String? _inspectionType;
  String? _inspectionStatus;
  String? _overallCondition;
  String? _wallCondition;
  String? _roofCondition;
  String? _electricalCondition;
  String? _plumbingCondition;

  // Checkboxes (Risks)
  bool _fireHazard = false;
  bool _waterLeakage = false;
  bool _illegalMods = false;
  bool _structuralDamage = false;
  bool _highRiskMaterial = false;

  // Checkboxes (Safety)
  bool _fireSafety = false;
  bool _cctv = false;
  bool _smokeDetector = false;
  bool _security = false;

  @override
  void initState() {
    super.initState();
    final inspect = widget.caseModel.inspectionDetails;
    _inspectionDateController = TextEditingController(text: inspect?.inspectionDate ?? '');
    _inspectorNameController = TextEditingController(text: inspect?.inspectorName ?? '');
    _summaryController = TextEditingController(text: inspect?.inspectionSummary ?? '');
    _observationsController = TextEditingController(text: inspect?.riskObservations ?? '');
    _recommendedActionController = TextEditingController(text: inspect?.recommendedAction ?? '');

    _inspectionType = inspect?.inspectionType;
    _inspectionStatus = inspect?.inspectionStatus ?? 'Pending';
    _overallCondition = inspect?.overallPropertyCondition;
    _wallCondition = inspect?.wallCondition;
    _roofCondition = inspect?.roofCondition;
    _electricalCondition = inspect?.electricalCondition;
    _plumbingCondition = inspect?.plumbingCondition;

    _fireHazard = inspect?.fireHazardDetected ?? false;
    _waterLeakage = inspect?.waterLeakageDetected ?? false;
    _illegalMods = inspect?.illegalModifications ?? false;
    _structuralDamage = inspect?.structuralDamageDetected ?? false;
    _highRiskMaterial = inspect?.highRiskMaterialDetected ?? false;

    _fireSafety = inspect?.fireSafetyVerified ?? false;
    _cctv = inspect?.cctvVerified ?? false;
    _smokeDetector = inspect?.smokeDetectorVerified ?? false;
    _security = inspect?.securityVerified ?? false;
  }

  @override
  void dispose() {
    _inspectionDateController.dispose();
    _inspectorNameController.dispose();
    _summaryController.dispose();
    _observationsController.dispose();
    _recommendedActionController.dispose();
    super.dispose();
  }

  void _pickAndAnalyzeImage() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null) {
      setState(() {
        _selectedImageFile = result.files.first;
        _isLoading = true;
      });

      final api = Provider.of<ApiService>(context, listen: false);
      await api.uploadInspectionMedia(widget.caseModel.id, _selectedImageFile!);
      final extractedData = await api.extractInspectionData(_selectedImageFile!);

      if (extractedData != null) {
        setState(() {
          _structuralDamage = extractedData['structural_damage_detected'] ?? _structuralDamage;
          _waterLeakage = extractedData['water_leakage_detected'] ?? _waterLeakage;
          _fireHazard = extractedData['fire_hazard_detected'] ?? _fireHazard;
          if (extractedData['electrical_condition'] != null) _electricalCondition = extractedData['electrical_condition'];
          if (extractedData['risk_observations'] != null) _observationsController.text = extractedData['risk_observations'];
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('AI scan complete. Form populated.'), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('AI scanning failed.'), backgroundColor: Colors.red));
      }
      setState(() => _isLoading = false);
    }
  }

  void _pickReportFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );

    if (result != null) {
      setState(() {
        _selectedReportFile = result.files.first;
        _isLoading = true;
      });

      final api = Provider.of<ApiService>(context, listen: false);
      bool uploaded = await api.uploadInspectionMedia(widget.caseModel.id, _selectedReportFile!);
      final extractedData = await api.extractInspectionReport(_selectedReportFile!);

      if (extractedData != null) {
        setState(() {
          if (extractedData['inspection_date'] != null) _inspectionDateController.text = extractedData['inspection_date'];
          if (extractedData['inspector_name'] != null) _inspectorNameController.text = extractedData['inspector_name'];
          if (extractedData['inspection_type'] != null) _inspectionType = extractedData['inspection_type'];
          if (extractedData['inspection_status'] != null) _inspectionStatus = extractedData['inspection_status'];
          if (extractedData['overall_property_condition'] != null) _overallCondition = extractedData['overall_property_condition'];
          if (extractedData['wall_condition'] != null) _wallCondition = extractedData['wall_condition'];
          if (extractedData['roof_condition'] != null) _roofCondition = extractedData['roof_condition'];
          if (extractedData['electrical_condition'] != null) _electricalCondition = extractedData['electrical_condition'];
          if (extractedData['plumbing_condition'] != null) _plumbingCondition = extractedData['plumbing_condition'];
          
          if (extractedData['fire_hazard_detected'] != null) _fireHazard = extractedData['fire_hazard_detected'];
          if (extractedData['water_leakage_detected'] != null) _waterLeakage = extractedData['water_leakage_detected'];
          if (extractedData['illegal_modifications'] != null) _illegalMods = extractedData['illegal_modifications'];
          if (extractedData['structural_damage_detected'] != null) _structuralDamage = extractedData['structural_damage_detected'];
          if (extractedData['high_risk_material_detected'] != null) _highRiskMaterial = extractedData['high_risk_material_detected'];
          
          if (extractedData['fire_safety_verified'] != null) _fireSafety = extractedData['fire_safety_verified'];
          if (extractedData['cctv_verified'] != null) _cctv = extractedData['cctv_verified'];
          if (extractedData['smoke_detector_verified'] != null) _smokeDetector = extractedData['smoke_detector_verified'];
          if (extractedData['security_verified'] != null) _security = extractedData['security_verified'];
          
          if (extractedData['inspection_summary'] != null) _summaryController.text = extractedData['inspection_summary'];
          if (extractedData['risk_observations'] != null) _observationsController.text = extractedData['risk_observations'];
          if (extractedData['recommended_action'] != null) _recommendedActionController.text = extractedData['recommended_action'];
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inspection report data loaded.'), backgroundColor: Colors.green));
      } else if (uploaded) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report file uploaded.'), backgroundColor: Colors.orange));
      }
      setState(() => _isLoading = false);
    }
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      "inspection_date": _inspectionDateController.text,
      "inspector_name": _inspectorNameController.text,
      "inspection_type": _inspectionType,
      "inspection_status": _inspectionStatus ?? "Pending",
      "overall_property_condition": _overallCondition,
      "wall_condition": _wallCondition,
      "roof_condition": _roofCondition,
      "electrical_condition": _electricalCondition,
      "plumbing_condition": _plumbingCondition,
      "fire_hazard_detected": _fireHazard,
      "water_leakage_detected": _waterLeakage,
      "illegal_modifications": _illegalMods,
      "structural_damage_detected": _structuralDamage,
      "high_risk_material_detected": _highRiskMaterial,
      "fire_safety_verified": _fireSafety,
      "cctv_verified": _cctv,
      "smoke_detector_verified": _smokeDetector,
      "security_verified": _security,
      "inspection_summary": _summaryController.text,
      "risk_observations": _observationsController.text,
      "recommended_action": _recommendedActionController.text,
    };

    final api = Provider.of<ApiService>(context, listen: false);
    final future = () async {
      bool ok = await api.submitInspectionDetails(widget.caseModel.id, data);
      if (ok) {
        await api.analyzeCase(widget.caseModel.id, isFinal: false);
        return true;
      }
      return false;
    }();

    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StageProcessingLoadingScreen(
          processingFuture: future,
          stageTitle: "Analyzing Survey Report",
          loadingTexts: const [
            "Saving site inspection report...",
            "Processing survey questionnaires...",
            "Scanning uploaded site media...",
            "Evaluating structural integrity indicators..."
          ],
          successText: "Done! Inspection report analysis completed.",
          errorText: "Failed to save inspection report. Please try again.",
        ),
      ),
    );

    if (success == true) {
      widget.onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: widget.activeTab == "INPUT" ? _buildInputView() : _buildOutputView(),
      ),
    );
  }

  Widget _buildInputView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F0F10) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
          width: 1.5,
        ),
      ),
      child: _isLoading
          ? const Center(child: Padding(padding: EdgeInsets.all(40.0), child: CircularProgressIndicator()))
          : Form(
              key: _formKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 700;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isWide)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 2,
                                child: _buildFormFields(isDark),
                              ),
                              const SizedBox(width: 32),
                              VerticalDivider(
                                width: 1,
                                thickness: 1.5,
                                color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
                              ),
                              const SizedBox(width: 32),
                              Expanded(
                                flex: 1,
                                child: _buildUploadArea(isDark),
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildUploadArea(isDark),
                            const SizedBox(height: 32),
                            _buildFormFields(isDark),
                          ],
                        ),
                    ],
                  );
                },
              ),
            ),
    );
  }

  Widget _buildFormFields(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.edit_note, size: 22, color: isDark ? Colors.white : Colors.black),
            const SizedBox(width: 8),
            Text(
              "MANUAL MODE",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : Colors.black,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Divider(
          thickness: 1.5,
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
        ),
        const SizedBox(height: 16),
        Text(
          "Survey Metadata",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField("Survey Date (YYYY-MM-DD)", _inspectionDateController)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("Inspector Name", _inspectorNameController)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildDropdown("Survey Type", _inspectionType, ['Initial', 'Re-evaluation', 'Follow-up', 'Audit'], (v) => setState(() => _inspectionType = v))),
            const SizedBox(width: 12),
            Expanded(child: _buildDropdown("Survey Status", _inspectionStatus, ['Pending', 'Completed', 'In Progress'], (v) => setState(() => _inspectionStatus = v))),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          "Property Condition Parameters",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildDropdown("Overall Condition", _overallCondition, ['Excellent', 'Good', 'Fair', 'Poor', 'Critical'], (v) => setState(() => _overallCondition = v))),
            const SizedBox(width: 12),
            Expanded(child: _buildDropdown("Wall Structural Condition", _wallCondition, ['Good', 'Cracked', 'Damp', 'Damaged'], (v) => setState(() => _wallCondition = v))),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildDropdown("Roof Quality", _roofCondition, ['Good', 'Leaking', 'Damaged'], (v) => setState(() => _roofCondition = v))),
            const SizedBox(width: 12),
            Expanded(child: _buildDropdown("Electrical Safety", _electricalCondition, ['Good', 'Outdated', 'Exposed Wiring', 'Defective'], (v) => setState(() => _electricalCondition = v))),
          ],
        ),
        const SizedBox(height: 12),
        _buildDropdown("Plumbing Safety", _plumbingCondition, ['Good', 'Leaking', 'Rusting', 'Defective'], (v) => setState(() => _plumbingCondition = v)),
        const SizedBox(height: 24),

        Text(
          "Hazard & Risk Detection Indicators",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _buildCheckbox("Potential Fire Hazard Detected", _fireHazard, (v) => setState(() => _fireHazard = v ?? false)),
            _buildCheckbox("Active Dampness or Water Leakage", _waterLeakage, (v) => setState(() => _waterLeakage = v ?? false)),
            _buildCheckbox("Unapproved/Illegal Structural Modifications", _illegalMods, (v) => setState(() => _illegalMods = v ?? false)),
            _buildCheckbox("Severe Wall/Foundation Structural Damage", _structuralDamage, (v) => setState(() => _structuralDamage = v ?? false)),
            _buildCheckbox("Combustible/High-Risk Material Detected", _highRiskMaterial, (v) => setState(() => _highRiskMaterial = v ?? false)),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          "Active Safety Controls",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _buildCheckbox("Fire Fighting Equipment Onsite", _fireSafety, (v) => setState(() => _fireSafety = v ?? false)),
            _buildCheckbox("Surveillance CCTV Active", _cctv, (v) => setState(() => _cctv = v ?? false)),
            _buildCheckbox("Smoke Alarms Installed", _smokeDetector, (v) => setState(() => _smokeDetector = v ?? false)),
            _buildCheckbox("24/7 Security Patrol Onsite", _security, (v) => setState(() => _security = v ?? false)),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          "Surveyor Remarks",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        _buildTextField("Inspection Summary Notes", _summaryController, maxLines: 2),
        const SizedBox(height: 12),
        _buildTextField("Observed Risk Factors Details", _observationsController, maxLines: 2),
        const SizedBox(height: 12),
        _buildTextField("Recommended Action Tasks", _recommendedActionController, maxLines: 2),

        const SizedBox(height: 32),
        Center(
          child: SizedBox(
            height: 40,
            child: ElevatedButton(
              onPressed: _submitForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? Colors.white : Colors.black,
                foregroundColor: isDark ? Colors.black : Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isDark ? Colors.white : Colors.black,
                    width: 1.5,
                  ),
                ),
              ),
              child: const Text(
                "Save & Next",
                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadArea(bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.psychology, size: 22, color: isDark ? Colors.white : Colors.black),
            const SizedBox(width: 8),
            Text(
              "AUTO MODE",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : Colors.black,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Divider(
          thickness: 1.5,
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
        ),
        const SizedBox(height: 16),
        Text(
          "Survey Media Upload",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            "Upload site photos or surveyor PDF reports to automatically extract and populate conditions.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
        ),
        const SizedBox(height: 32),
        
        // Site Photo Box
        InkWell(
          onTap: _pickAndAnalyzeImage,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 280,
            height: 150,
            child: CustomPaint(
              painter: DashedBorderPainter(
                color: isDark ? const Color(0xFF27272A) : Colors.black87,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF131314) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_a_photo_outlined,
                      size: 32,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        _selectedImageFile?.name ?? "Upload Site Inspection Photo",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        
        const SizedBox(height: 24),
        
        // PDF Report Box
        InkWell(
          onTap: _pickReportFile,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 280,
            height: 150,
            child: CustomPaint(
              painter: DashedBorderPainter(
                color: isDark ? const Color(0xFF27272A) : Colors.black87,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF131314) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 32,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        _selectedReportFile?.name ?? "Upload Survey Report PDF",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOutputView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inspect = widget.caseModel.inspectionDetails;

    if (inspect == null) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F0F10) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
            width: 1.5,
          ),
        ),
        child: const Center(
          child: Text("No inspection details found. Please complete the Input Form."),
        ),
      );
    }

    return Column(
      children: [
        // Meta inspection data
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F0F10) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Inspection Overview",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                  letterSpacing: 0.5,
                ),
              ),
              const Divider(height: 32),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        _buildInfoRow("Inspector", inspect.inspectorName ?? 'N/A', Icons.person),
                        _buildInfoRow("Survey Date", inspect.inspectionDate ?? 'N/A', Icons.calendar_today),
                        _buildInfoRow("Survey Type", inspect.inspectionType ?? 'N/A', Icons.explore),
                        _buildInfoRow("Survey Status", inspect.inspectionStatus ?? 'N/A', Icons.verified_user),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      children: [
                        _buildInfoRow("Overall Condition", inspect.overallPropertyCondition ?? 'N/A', Icons.bar_chart),
                        _buildInfoRow("Walls Condition", inspect.wallCondition ?? 'N/A', Icons.architecture),
                        _buildInfoRow("Roof Condition", inspect.roofCondition ?? 'N/A', Icons.roofing),
                        _buildInfoRow("Electrical Health", inspect.electricalCondition ?? 'N/A', Icons.bolt),
                      ],
                    ),
                  )
                ],
              ),
              const Divider(height: 32),
              // Safety checklist findings
              Text(
                "SAFETY CONTROLS VERIFICATION:",
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.white30 : Colors.black38),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildCheckResult("Fire Safety Kit", inspect.fireSafetyVerified)),
                  Expanded(child: _buildCheckResult("CCTV Active", inspect.cctvVerified)),
                  Expanded(child: _buildCheckResult("Smoke Detectors", inspect.smokeDetectorVerified)),
                  Expanded(child: _buildCheckResult("24/7 Security", inspect.securityVerified)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // AI vision scan crack/leak report
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F0F10) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "AI Computer Vision Damage Detection Report",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                  letterSpacing: 0.5,
                ),
              ),
              const Divider(height: 32),
              Row(
                children: [
                  Expanded(child: _buildRiskBadge("Structural damage detected", inspect.structuralDamageDetected)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildRiskBadge("Water leaks/dampness", inspect.waterLeakageDetected)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildRiskBadge("Potential Fire Hazard", inspect.fireHazardDetected)),
                ],
              ),

            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRiskBadge(String title, bool detected) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: detected
            ? Colors.redAccent.withOpacity(0.08)
            : Colors.green.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: detected ? Colors.redAccent : Colors.green,
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            detected ? Icons.warning_amber_rounded : Icons.check_circle_outline,
            color: detected ? Colors.redAccent : Colors.green,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: detected ? Colors.redAccent : Colors.green,
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCheckResult(String label, bool verified) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : const Color(0xFFF9F9FB),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7)),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Icon(
            verified ? Icons.check_circle : Icons.cancel_outlined,
            color: verified ? Colors.green : Colors.grey,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: isDark ? Colors.white30 : Colors.black38),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87)),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCheckbox(String label, bool value, ValueChanged<bool?> onChanged) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () => onChanged(!value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: isDark ? Colors.white : Colors.black,
            checkColor: isDark ? Colors.black : Colors.white,
            side: BorderSide(
              color: isDark ? Colors.white60 : Colors.black87,
              width: 1.5,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(String label, String? value, List<String> items, ValueChanged<String?> onChanged) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Safeguard to dynamically add unrecognized backend-extracted values
    List<String> validItems = List.from(items);
    if (value != null && !validItems.contains(value)) {
      validItems.add(value);
    }

    return DropdownButtonFormField<String>(
      value: value,
      dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      style: TextStyle(
        color: isDark ? Colors.white : Colors.black,
        fontSize: 16,
        fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
      ),
      decoration: _inputDecoration(label, Icons.list),
      items: validItems.map((String val) {
        return DropdownMenuItem<String>(value: val, child: Text(val));
      }).toList(),
      onChanged: onChanged,
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFFA1A1AA) : Colors.black87,
        fontSize: 15,
        fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
      ),
      prefixIcon: Icon(
        icon,
        size: 18,
        color: isDark ? const Color(0xFFA1A1AA) : Colors.black87,
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF27272A) : Colors.black,
          width: 1.5,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF27272A) : Colors.black,
          width: 1.5,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isDark ? Colors.white : Colors.black,
          width: 2.2,
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(
        color: isDark ? Colors.white : Colors.black,
        fontSize: 16,
        fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
      ),
      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
      decoration: _inputDecoration(label, Icons.edit),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;

  DashedBorderPainter({
    this.color = Colors.white24,
    this.strokeWidth = 1.2,
    this.gap = 5.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(8),
    ));

    double dashWidth = 6.0;
    double dashSpace = 4.0;
    
    Path dashPath = Path();
    for (PathMetric pathMetric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < pathMetric.length) {
        dashPath.addPath(
          pathMetric.extractPath(distance, distance + dashWidth),
          Offset.zero,
        );
        distance += dashWidth + dashSpace;
      }
    }
    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

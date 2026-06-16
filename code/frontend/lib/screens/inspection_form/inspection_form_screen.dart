import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_loader.dart';
import '../case_details/case_progress_header.dart';
import 'dart:convert';

class InspectionFormScreen extends StatefulWidget {
  final String caseId;
  const InspectionFormScreen({Key? key, required this.caseId}) : super(key: key);

  @override
  State<InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState extends State<InspectionFormScreen> {
  bool _isLoading = false;
  PlatformFile? _selectedReportFile;
  PlatformFile? _selectedImageFile;
  Map<String, dynamic>? _aiAnalysisResult;

  // Section 1 Controllers & Dropdowns
  final _inspectionDateController = TextEditingController();
  final _inspectorNameController = TextEditingController();
  String? _inspectionType;
  String? _inspectionStatus;

  // Section 2 Dropdowns
  String? _overallCondition;
  String? _wallCondition;
  String? _roofCondition;
  String? _electricalCondition;
  String? _plumbingCondition;

  // Section 3 Checkboxes (Risk Indicators)
  bool _fireHazard = false;
  bool _waterLeakage = false;
  bool _illegalMods = false;
  bool _structuralDamage = false;
  bool _highRiskMaterial = false;

  // Section 4 Checkboxes (Safety Validation)
  bool _fireSafety = false;
  bool _cctv = false;
  bool _smokeDetector = false;
  bool _security = false;

  // Section 6 Remarks
  final _summaryController = TextEditingController();
  final _observationsController = TextEditingController();
  final _recommendedActionController = TextEditingController();

  void _pickAndAnalyzeImage() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );

    if (result != null) {
      setState(() {
        _selectedImageFile = result.files.first;
        _isLoading = true;
      });

      final api = Provider.of<ApiService>(context, listen: false);
      
      // Upload media first
      bool uploaded = await api.uploadInspectionMedia(widget.caseId, _selectedImageFile!);
      
      // Run AI Extraction
      final extractedData = await api.extractInspectionData(_selectedImageFile!);
      
      if (extractedData != null) {
        setState(() {
          _aiAnalysisResult = extractedData;
          // Auto-fill form fields based on AI analysis
          _structuralDamage = extractedData['structural_damage_detected'] ?? _structuralDamage;
          _waterLeakage = extractedData['water_leakage_detected'] ?? _waterLeakage;
          _fireHazard = extractedData['fire_hazard_detected'] ?? _fireHazard;
          
          if (extractedData['electrical_condition'] != null) {
             _electricalCondition = extractedData['electrical_condition'];
          }
          if (extractedData['risk_observations'] != null) {
             _observationsController.text = extractedData['risk_observations'];
          }
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('AI Analysis complete. Form updated.'), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('AI Analysis failed. Please fill manually.'), backgroundColor: Colors.red),
        );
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
      bool uploaded = await api.uploadInspectionMedia(widget.caseId, _selectedReportFile!);

      // Also extract the form fields from the PDF Report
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
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report data extracted and form updated.'), backgroundColor: Colors.green),
        );
      } else if (uploaded) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report uploaded. Data extraction failed.'), backgroundColor: Colors.orange),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to upload report.'), backgroundColor: Colors.red),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  void _submitForm() async {
    setState(() => _isLoading = true);
    
    Map<String, dynamic> data = {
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
    bool success = await api.submitInspectionDetails(widget.caseId, data);
    
    // We do NOT call analyzeCase immediately, because the user wants to see the before/after comparison.
    // They will trigger the final analysis later, or we can trigger the non-final analysis here to get the new risk score.
    if (success) {
      await api.analyzeCase(widget.caseId, isFinal: false);
    }
    
    setState(() => _isLoading = false);
    if (success) {
      if (mounted) Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save inspection details.'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Stage 4: Inspection & Survey"),
      ),
      body: _isLoading 
          ? const CustomLoader(message: "Processing...")
          : Column(
              children: [
                const CaseProgressHeader(currentStage: 4),
                Expanded(
                  child: Row(
                    children: [
                      // Left Pane: Form
                      Expanded(
                        flex: 1,
                        child: Container(
                          color: Theme.of(context).colorScheme.surface,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionTitle("Inspection Summary"),
                                Row(
                                  children: [
                                    Expanded(child: _buildTextField("Inspection Date (DD-MM-YYYY)", _inspectionDateController)),
                                    const SizedBox(width: 16),
                                    Expanded(child: _buildTextField("Inspector Name", _inspectorNameController)),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(child: _buildDropdown("Inspection Type", _inspectionType, ['Physical Visit', 'Remote Inspection', 'Video Inspection', 'Third Party Survey'], (v) => setState(() => _inspectionType = v))),
                                    const SizedBox(width: 16),
                                    Expanded(child: _buildDropdown("Inspection Status", _inspectionStatus, ['Completed', 'Pending', 'Reinspection Required'], (v) => setState(() => _inspectionStatus = v))),
                                  ],
                                ),
                                const SizedBox(height: 32),

                                _buildSectionTitle("Property Condition Assessment"),
                                Row(
                                  children: [
                                    Expanded(child: _buildDropdown("Overall Condition", _overallCondition, ['Excellent', 'Good', 'Average', 'Poor'], (v) => setState(() => _overallCondition = v))),
                                    const SizedBox(width: 16),
                                    Expanded(child: _buildDropdown("Wall Condition", _wallCondition, ['No Damage', 'Minor Cracks', 'Major Cracks', 'Water Damage'], (v) => setState(() => _wallCondition = v))),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(child: _buildDropdown("Roof Condition", _roofCondition, ['Excellent', 'Minor Leakage', 'Visible Damage', 'Major Structural Damage'], (v) => setState(() => _roofCondition = v))),
                                    const SizedBox(width: 16),
                                    Expanded(child: _buildDropdown("Electrical Condition", _electricalCondition, ['Safe', 'Minor Issues', 'Unsafe Wiring'], (v) => setState(() => _electricalCondition = v))),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _buildDropdown("Plumbing Condition", _plumbingCondition, ['Good', 'Leakage Found', 'Major Damage'], (v) => setState(() => _plumbingCondition = v)),
                                const SizedBox(height: 32),

                                _buildSectionTitle("Risk Indicators"),
                                Wrap(
                                  spacing: 16,
                                  runSpacing: 8,
                                  children: [
                                    _buildCheckbox("Fire Hazard", _fireHazard, (v) => setState(() => _fireHazard = v!)),
                                    _buildCheckbox("Water Leakage", _waterLeakage, (v) => setState(() => _waterLeakage = v!)),
                                    _buildCheckbox("Illegal Modifications", _illegalMods, (v) => setState(() => _illegalMods = v!)),
                                    _buildCheckbox("Structural Damage", _structuralDamage, (v) => setState(() => _structuralDamage = v!)),
                                    _buildCheckbox("High Risk Material", _highRiskMaterial, (v) => setState(() => _highRiskMaterial = v!)),
                                  ],
                                ),
                                const SizedBox(height: 32),

                                _buildSectionTitle("Safety Validation"),
                                Wrap(
                                  spacing: 16,
                                  runSpacing: 8,
                                  children: [
                                    _buildCheckbox("Fire Safety Verified", _fireSafety, (v) => setState(() => _fireSafety = v!)),
                                    _buildCheckbox("CCTV Verified", _cctv, (v) => setState(() => _cctv = v!)),
                                    _buildCheckbox("Smoke Detector Verified", _smokeDetector, (v) => setState(() => _smokeDetector = v!)),
                                    _buildCheckbox("Security Verified", _security, (v) => setState(() => _security = v!)),
                                  ],
                                ),
                                const SizedBox(height: 32),

                                _buildSectionTitle("Inspector Remarks"),
                                _buildTextField("Inspection Summary", _summaryController, maxLines: 3),
                                const SizedBox(height: 16),
                                _buildTextField("Risk Observations", _observationsController, maxLines: 3),
                                const SizedBox(height: 16),
                                _buildTextField("Recommended Action", _recommendedActionController, maxLines: 2),

                                const SizedBox(height: 48),
                                Center(
                                  child: ElevatedButton(
                                    onPressed: _submitForm,
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                    child: const Text("Save Inspection"),
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Right Pane: Upload & AI Analysis
                      Expanded(
                        flex: 1,
                        child: Container(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Inspection Media & AI Analysis", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 16),
                                  const Text(
                                    "Upload the official Inspection Report (PDF/Doc) and Property Images for AI Analysis.",
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                  const SizedBox(height: 48),

                                  // Report Upload
                                  const Text("1. Official Inspection Report", style: TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 12),
                                  Center(
                                    child: InkWell(
                                      onTap: _pickReportFile,
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        width: double.infinity,
                                        height: 120,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.surface,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: Colors.grey.withOpacity(0.3)),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.description, size: 48, color: Theme.of(context).colorScheme.secondary),
                                            const SizedBox(height: 12),
                                            Text(
                                              _selectedReportFile != null ? _selectedReportFile!.name : "Click to Upload Report (PDF)",
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 32),

                                  // Image Upload & AI
                                  const Text("2. Property Image (AI Analysis)", style: TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 12),
                                  Center(
                                    child: InkWell(
                                      onTap: _pickAndAnalyzeImage,
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        width: double.infinity,
                                        height: 160,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.surface,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: Colors.grey.withOpacity(0.3)),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.camera_alt, size: 48, color: Theme.of(context).colorScheme.primary),
                                            const SizedBox(height: 12),
                                            Text(
                                              _selectedImageFile != null ? _selectedImageFile!.name : "Click to Upload Image for AI Analysis",
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 48),
                                  if (_aiAnalysisResult != null) ...[
                                    const Text("AI Analysis Result", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.grey.withOpacity(0.3)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _buildAiFlag("Structural Damage", _aiAnalysisResult!['structural_damage_detected'] ?? false),
                                          const SizedBox(height: 8),
                                          _buildAiFlag("Water Leakage", _aiAnalysisResult!['water_leakage_detected'] ?? false),
                                          const SizedBox(height: 8),
                                          _buildAiFlag("Fire Hazard", _aiAnalysisResult!['fire_hazard_detected'] ?? false),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              const Text("Electrical Condition: ", style: TextStyle(fontWeight: FontWeight.bold)),
                                              Text(_aiAnalysisResult!['electrical_condition'] ?? 'Unknown', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
                                            ],
                                          ),
                                          const Divider(height: 32),
                                          const Text("Observations:", style: TextStyle(fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 4),
                                          Text(_aiAnalysisResult!['risk_observations'] ?? 'None'),
                                        ],
                                      ),
                                    )
                                  ]
                                ],
                              ),
                            ),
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

  Widget _buildAiFlag(String label, bool isDetected) {
    return Row(
      children: [
        Icon(isDetected ? Icons.warning_amber_rounded : Icons.check_circle_outline, color: isDetected ? Colors.red : Colors.green, size: 20),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(isDetected ? "Detected" : "Clear", style: TextStyle(color: isDetected ? Colors.red : Colors.green, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false, int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        filled: true,
        fillColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
    );
  }

  Widget _buildDropdown(String label, String? value, List<String> items, void Function(String?) onChanged) {
    String? validValue = items.contains(value) ? value : null;
    
    return DropdownButtonFormField<String>(
      value: validValue,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        filled: true,
        fillColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildCheckbox(String label, bool value, void Function(bool?) onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(value: value, onChanged: onChanged),
        Text(label),
      ],
    );
  }
}

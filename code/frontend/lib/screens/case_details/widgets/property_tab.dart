import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../../models/case_model.dart';
import '../../../services/api_service.dart';
import '../../case_form/stage_processing_loading_screen.dart';

class PropertyTab extends StatefulWidget {
  final CaseModel caseModel;
  final String activeTab; // "INPUT" or "OUTPUT"
  final VoidCallback onRefresh;

  const PropertyTab({
    Key? key,
    required this.caseModel,
    required this.activeTab,
    required this.onRefresh,
  }) : super(key: key);

  @override
  State<PropertyTab> createState() => _PropertyTabState();
}

class _PropertyTabState extends State<PropertyTab> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  PlatformFile? _selectedFile;

  // Form Controllers
  late TextEditingController _propertyValueController;
  late TextEditingController _sumInsuredController;
  late TextEditingController _addr1Controller;
  late TextEditingController _addr2Controller;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _countryController;
  late TextEditingController _pincodeController;
  late TextEditingController _yearBuiltController;
  late TextEditingController _sqFtController;
  late TextEditingController _numFloorsController;
  late TextEditingController _floorNumController;

  // Dropdowns
  String? _propertyType;
  String? _propertyUse;
  String? _constructionType;
  String? _roofType;
  String? _occupancyStatus;
  String? _ownershipType;

  // Checkboxes
  bool _fireSafety = false;
  bool _smokeDetectors = false;
  bool _cctv = false;
  bool _securityGuard = false;
  bool _sprinklers = false;

  @override
  void initState() {
    super.initState();
    final prop = widget.caseModel.propertyDetails;
    _propertyValueController = TextEditingController(text: prop?.propertyValue?.toString() ?? '');
    _sumInsuredController = TextEditingController(text: prop?.sumInsured?.toString() ?? '');
    _addr1Controller = TextEditingController(text: prop?.addressLine1 ?? '');
    _addr2Controller = TextEditingController(text: prop?.addressLine2 ?? '');
    _cityController = TextEditingController(text: prop?.city ?? '');
    _stateController = TextEditingController(text: prop?.state ?? '');
    _countryController = TextEditingController(text: prop?.country ?? '');
    _pincodeController = TextEditingController(text: prop?.pincode ?? '');
    _yearBuiltController = TextEditingController(text: prop?.yearBuilt?.toString() ?? '');
    _sqFtController = TextEditingController(text: prop?.squareFootage?.toString() ?? '');
    _numFloorsController = TextEditingController(text: prop?.numberOfFloors?.toString() ?? '');
    _floorNumController = TextEditingController(text: prop?.floorNumber?.toString() ?? '');

    _propertyType = prop?.propertyType;
    _propertyUse = prop?.propertyUse;
    _constructionType = prop?.constructionType;
    _roofType = prop?.roofType;
    _occupancyStatus = prop?.occupancyStatus;
    _ownershipType = prop?.ownershipType;

    _fireSafety = prop?.fireSafetyAvailable ?? false;
    _smokeDetectors = prop?.smokeDetectors ?? false;
    _cctv = prop?.cctvAvailable ?? false;
    _securityGuard = prop?.securityGuard ?? false;
    _sprinklers = prop?.sprinklerSystem ?? false;
  }

  @override
  void dispose() {
    _propertyValueController.dispose();
    _sumInsuredController.dispose();
    _addr1Controller.dispose();
    _addr2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _pincodeController.dispose();
    _yearBuiltController.dispose();
    _sqFtController.dispose();
    _numFloorsController.dispose();
    _floorNumController.dispose();
    super.dispose();
  }

  void _pickAndExtractFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );

    if (result != null) {
      setState(() {
        _selectedFile = result.files.first;
        _isLoading = true;
      });

      final api = Provider.of<ApiService>(context, listen: false);
      final extractedData = await api.extractPropertyData(_selectedFile!);
      
      if (extractedData != null) {
        setState(() {
          _propertyType = extractedData['property_type'];
          _propertyUse = extractedData['property_use'];
          if (extractedData['property_value'] != null) _propertyValueController.text = extractedData['property_value'].toString();
          if (extractedData['sum_insured'] != null) _sumInsuredController.text = extractedData['sum_insured'].toString();
          
          _addr1Controller.text = extractedData['address_line_1'] ?? '';
          _addr2Controller.text = extractedData['address_line_2'] ?? '';
          _cityController.text = extractedData['city'] ?? '';
          _stateController.text = extractedData['state'] ?? '';
          _countryController.text = extractedData['country'] ?? '';
          _pincodeController.text = extractedData['pincode'] ?? '';

          if (extractedData['year_built'] != null) _yearBuiltController.text = extractedData['year_built'].toString();
          if (extractedData['square_footage'] != null) _sqFtController.text = extractedData['square_footage'].toString();
          if (extractedData['number_of_floors'] != null) _numFloorsController.text = extractedData['number_of_floors'].toString();
          if (extractedData['floor_number'] != null) _floorNumController.text = extractedData['floor_number'].toString();

          _constructionType = extractedData['construction_type'];
          _roofType = extractedData['roof_type'];
          _occupancyStatus = extractedData['occupancy_status'];
          _ownershipType = extractedData['ownership_type'];

          _fireSafety = extractedData['fire_safety_available'] ?? false;
          _smokeDetectors = extractedData['smoke_detectors'] ?? false;
          _cctv = extractedData['cctv_available'] ?? false;
          _securityGuard = extractedData['security_guard'] ?? false;
          _sprinklers = extractedData['sprinkler_system'] ?? false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data extracted successfully! Please verify.'), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to extract data. Please fill manually.'), backgroundColor: Colors.red),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      "property_type": _propertyType,
      "property_use": _propertyUse,
      "property_value": double.tryParse(_propertyValueController.text),
      "sum_insured": double.tryParse(_sumInsuredController.text),
      "address_line_1": _addr1Controller.text,
      "address_line_2": _addr2Controller.text,
      "city": _cityController.text,
      "state": _stateController.text,
      "country": _countryController.text,
      "pincode": _pincodeController.text,
      "year_built": int.tryParse(_yearBuiltController.text),
      "square_footage": double.tryParse(_sqFtController.text),
      "number_of_floors": int.tryParse(_numFloorsController.text),
      "floor_number": int.tryParse(_floorNumController.text),
      "construction_type": _constructionType,
      "roof_type": _roofType,
      "occupancy_status": _occupancyStatus,
      "ownership_type": _ownershipType,
      "fire_safety_available": _fireSafety,
      "smoke_detectors": _smokeDetectors,
      "cctv_available": _cctv,
      "security_guard": _securityGuard,
      "sprinkler_system": _sprinklers,
    };

    final api = Provider.of<ApiService>(context, listen: false);
    final future = () async {
      bool ok = await api.submitPropertyDetails(widget.caseModel.id, data);
      if (ok) {
        await api.analyzeCase(widget.caseModel.id);
        return true;
      }
      return false;
    }();

    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StageProcessingLoadingScreen(
          processingFuture: future,
          stageTitle: "Analyzing Property Risks",
          loadingTexts: const [
            "Saving property details...",
            "Extracting property location metrics...",
            "Analyzing spatial hazard scores...",
            "Calculating initial property risk index..."
          ],
          successText: "Done! Property analysis completed successfully.",
          errorText: "Failed to save property details. Please try again.",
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
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(40.0),
                child: CircularProgressIndicator(),
              ),
            )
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
        Text(
          "Basic Information",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDropdown(
                "Property Type",
                _propertyType,
                ['Apartment', 'Independent House', 'Villa', 'Commercial Office', 'Shop', 'Warehouse'],
                (v) => setState(() => _propertyType = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDropdown(
                "Property Use",
                _propertyUse,
                ['Residential', 'Rental', 'Commercial', 'Industrial'],
                (v) => setState(() => _propertyUse = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField("Property Value", _propertyValueController, isNumber: true)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("Sum Insured", _sumInsuredController, isNumber: true)),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          "Property Address",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        _buildTextField("Address Line 1", _addr1Controller),
        const SizedBox(height: 12),
        _buildTextField("Address Line 2", _addr2Controller),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField("City", _cityController)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("State", _stateController)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField("Country", _countryController)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("Pincode", _pincodeController)),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          "Structural Details",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField("Year Built", _yearBuiltController, isNumber: true)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("Square Footage", _sqFtController, isNumber: true)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField("Number of Floors", _numFloorsController, isNumber: true)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("Floor Number", _floorNumController, isNumber: true)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDropdown(
                "Construction Type",
                _constructionType,
                ['RCC', 'Brick', 'Steel', 'Wooden'],
                (v) => setState(() => _constructionType = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDropdown(
                "Roof Type",
                _roofType,
                ['Concrete', 'Tile', 'Metal'],
                (v) => setState(() => _roofType = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          "Occupancy Information",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDropdown(
                "Occupancy Status",
                _occupancyStatus,
                ['Occupied', 'Vacant', 'Under Construction'],
                (v) => setState(() => _occupancyStatus = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDropdown(
                "Ownership Type",
                _ownershipType,
                ['Owned', 'Rented', 'Leased'],
                (v) => setState(() => _ownershipType = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          "Safety Features",
          style: TextStyle(
            fontSize: 14,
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
            _buildCheckbox("Fire Safety", _fireSafety, (v) => setState(() => _fireSafety = v ?? false)),
            _buildCheckbox("Smoke Detectors", _smokeDetectors, (v) => setState(() => _smokeDetectors = v ?? false)),
            _buildCheckbox("CCTV", _cctv, (v) => setState(() => _cctv = v ?? false)),
            _buildCheckbox("Security Guard", _securityGuard, (v) => setState(() => _securityGuard = v ?? false)),
            _buildCheckbox("Sprinkler System", _sprinklers, (v) => setState(() => _sprinklers = v ?? false)),
          ],
        ),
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
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          "Document Upload (AUTO MODE)",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            "Upload a Google Forms Property PDF to automatically extract and fill the form fields.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
        ),
        const SizedBox(height: 32),
        InkWell(
          onTap: _pickAndExtractFile,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 280,
            height: 180,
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
                      Icons.cloud_upload_outlined,
                      size: 48,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        _selectedFile?.name ?? "propertyDetailsSid.pdf",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ),
                    if (_selectedFile != null) ...[
                      const SizedBox(height: 8),
                      const Text(
                        "FILE ATTACHED",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ],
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
    final prop = widget.caseModel.propertyDetails;
    final risk = widget.caseModel.riskAssessment;
    final premium = widget.caseModel.premiumDetails;

    if (prop == null) {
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
          child: Text("No property details found. Please complete the Input Form."),
        ),
      );
    }

    return Column(
      children: [
        // Grid detailing property spec details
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
                "Property Details Summary",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                  letterSpacing: 0.5,
                ),
              ),
              const Divider(height: 32),
              LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            _buildInfoRow("Property Type", prop.propertyType ?? 'N/A', Icons.home),
                            _buildInfoRow("Property Use", prop.propertyUse ?? 'N/A', Icons.business_center),
                            _buildInfoRow("Year Built", prop.yearBuilt?.toString() ?? 'N/A', Icons.date_range),
                            _buildInfoRow("Square Footage", "${prop.squareFootage ?? 'N/A'} sq ft", Icons.square_foot),
                            _buildInfoRow("Floors", "${prop.floorNumber ?? 0} of ${prop.numberOfFloors ?? 0}", Icons.layers),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          children: [
                            _buildInfoRow("Sum Value", "₹${prop.propertyValue?.toStringAsFixed(2) ?? 'N/A'}", Icons.monetization_on),
                            _buildInfoRow("Sum Insured", "₹${prop.sumInsured?.toStringAsFixed(2) ?? 'N/A'}", Icons.security),
                            _buildInfoRow("Construction", prop.constructionType ?? 'N/A', Icons.build),
                            _buildInfoRow("Roof Type", prop.roofType ?? 'N/A', Icons.home_work),
                            _buildInfoRow("Occupancy Status", prop.occupancyStatus ?? 'N/A', Icons.door_front_door),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const Divider(height: 32),
              _buildInfoRow("Address Reference", "${prop.addressLine1 ?? ''}, ${prop.addressLine2 ?? ''}, ${prop.city ?? ''}, ${prop.state ?? ''} - ${prop.pincode ?? ''}", Icons.location_on),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Risk & Premium Calculations
        if (risk != null || premium != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (risk != null)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(24),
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
                        const Text("RISK SCORE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              "${risk.riskScore}",
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getRiskColor(risk.riskCategory).withOpacity(0.15),
                                border: Border.all(color: _getRiskColor(risk.riskCategory)),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                risk.riskCategory.toUpperCase(),
                                style: TextStyle(color: _getRiskColor(risk.riskCategory), fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text("KEY DRIVERS:", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 8),
                        ...risk.keyRiskDrivers.map((driver) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text(driver.factor, style: const TextStyle(fontSize: 12))),
                                  const SizedBox(width: 8),
                                  Text(
                                    driver.impact,
                                    style: TextStyle(
                                      color: driver.impact.contains("High") ? Colors.redAccent : Colors.amber,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                ),
              if (risk != null && premium != null) const SizedBox(width: 24),
              if (premium != null)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(24),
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
                        const Text("PREMIUM ANALYSIS", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 16),
                        _buildPremiumRow("Base Premium", premium.basePremium),
                        _buildPremiumRow("Risk Adjustments", premium.riskAdjustments, isAdd: true),
                        _buildPremiumRow("Discounts", premium.discounts, isSub: true),
                        const Divider(),
                        _buildPremiumRow("Initial Premium Output", premium.finalPremium, isBold: true),
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: isDark ? Colors.white30 : Colors.black38),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black87)),
                Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPremiumRow(String label, double value, {bool isAdd = false, bool isSub = false, bool isBold = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String prefix = "";
    Color? valueColor;
    if (isAdd) {
      prefix = "+ ";
      valueColor = Colors.redAccent;
    } else if (isSub) {
      prefix = "- ";
      valueColor = Colors.green;
    } else if (isBold) {
      valueColor = isDark ? Colors.white : Colors.black;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.w900 : FontWeight.normal,
              fontSize: isBold ? 14 : 12,
              color: isBold ? (isDark ? Colors.white : Colors.black) : (isDark ? Colors.white70 : Colors.black87),
            ),
          ),
          Text(
            "$prefix₹${value.toStringAsFixed(2)}",
            style: TextStyle(
              fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
              fontSize: isBold ? 14 : 12,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Color _getRiskColor(String category) {
    switch (category.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.redAccent;
      default:
        return Colors.blue;
    }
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
        fontSize: 14,
        fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
      ),
      decoration: _inputDecoration(label, Icons.list),
      items: validItems.map((String val) {
        return DropdownMenuItem<String>(
          value: val,
          child: Text(val),
        );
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
        fontSize: 13,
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

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: controller,
      style: TextStyle(
        color: isDark ? Colors.white : Colors.black,
        fontSize: 14,
        fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
      ),
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
      decoration: _inputDecoration(label, isNumber ? Icons.numbers : Icons.edit),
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
              fontSize: 12,
              fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ],
      ),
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

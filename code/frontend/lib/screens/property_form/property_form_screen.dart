import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_loader.dart';
import '../case_details/case_progress_header.dart';

class PropertyFormScreen extends StatefulWidget {
  final String caseId;
  const PropertyFormScreen({Key? key, required this.caseId}) : super(key: key);

  @override
  State<PropertyFormScreen> createState() => _PropertyFormScreenState();
}

class _PropertyFormScreenState extends State<PropertyFormScreen> {
  bool _isLoading = false;
  PlatformFile? _selectedFile;

  // Form Controllers
  final _propertyValueController = TextEditingController();
  final _sumInsuredController = TextEditingController();
  
  final _addr1Controller = TextEditingController();
  final _addr2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _countryController = TextEditingController();
  final _pincodeController = TextEditingController();

  final _yearBuiltController = TextEditingController();
  final _sqFtController = TextEditingController();
  final _numFloorsController = TextEditingController();
  final _floorNumController = TextEditingController();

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
    setState(() => _isLoading = true);
    
    Map<String, dynamic> data = {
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
    bool success = await api.submitPropertyDetails(widget.caseId, data);
    
    if (success) {
      await api.analyzeCase(widget.caseId);
    }
    
    setState(() => _isLoading = false);
    if (success) {
      if (mounted) Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save property details.'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Stage 2: Property Details"),
      ),
      body: _isLoading 
          ? const CustomLoader(message: "Processing...")
          : Column(
              children: [
                const CaseProgressHeader(currentStage: 2),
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
                          _buildSectionTitle("Basic Information"),
                          Row(
                            children: [
                              Expanded(child: _buildDropdown("Property Type", _propertyType, ['Apartment', 'Independent House', 'Villa', 'Commercial Office', 'Shop', 'Warehouse'], (v) => setState(() => _propertyType = v))),
                              const SizedBox(width: 16),
                              Expanded(child: _buildDropdown("Property Use", _propertyUse, ['Residential', 'Rental', 'Commercial', 'Industrial'], (v) => setState(() => _propertyUse = v))),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: _buildTextField("Property Value", _propertyValueController, isNumber: true)),
                              const SizedBox(width: 16),
                              Expanded(child: _buildTextField("Sum Insured", _sumInsuredController, isNumber: true)),
                            ],
                          ),
                          const SizedBox(height: 32),

                          _buildSectionTitle("Property Address"),
                          _buildTextField("Address Line 1", _addr1Controller),
                          const SizedBox(height: 16),
                          _buildTextField("Address Line 2", _addr2Controller),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: _buildTextField("City", _cityController)),
                              const SizedBox(width: 16),
                              Expanded(child: _buildTextField("State", _stateController)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: _buildTextField("Country", _countryController)),
                              const SizedBox(width: 16),
                              Expanded(child: _buildTextField("Pincode", _pincodeController)),
                            ],
                          ),
                          const SizedBox(height: 32),

                          _buildSectionTitle("Structural Details"),
                          Row(
                            children: [
                              Expanded(child: _buildTextField("Year Built", _yearBuiltController, isNumber: true)),
                              const SizedBox(width: 16),
                              Expanded(child: _buildTextField("Square Footage", _sqFtController, isNumber: true)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: _buildTextField("Number of Floors", _numFloorsController, isNumber: true)),
                              const SizedBox(width: 16),
                              Expanded(child: _buildTextField("Floor Number", _floorNumController, isNumber: true)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: _buildDropdown("Construction Type", _constructionType, ['RCC', 'Brick', 'Steel', 'Wooden', 'Mixed'], (v) => setState(() => _constructionType = v))),
                              const SizedBox(width: 16),
                              Expanded(child: _buildDropdown("Roof Type", _roofType, ['Concrete', 'Tile', 'Metal', 'Wooden'], (v) => setState(() => _roofType = v))),
                            ],
                          ),
                          const SizedBox(height: 32),

                          _buildSectionTitle("Occupancy Information"),
                          Row(
                            children: [
                              Expanded(child: _buildDropdown("Occupancy Status", _occupancyStatus, ['Occupied', 'Vacant', 'Under Construction'], (v) => setState(() => _occupancyStatus = v))),
                              const SizedBox(width: 16),
                              Expanded(child: _buildDropdown("Ownership Type", _ownershipType, ['Owned', 'Rented', 'Leased'], (v) => setState(() => _ownershipType = v))),
                            ],
                          ),
                          const SizedBox(height: 32),

                          _buildSectionTitle("Safety Features"),
                          Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              _buildCheckbox("Fire Safety", _fireSafety, (v) => setState(() => _fireSafety = v!)),
                              _buildCheckbox("Smoke Detectors", _smokeDetectors, (v) => setState(() => _smokeDetectors = v!)),
                              _buildCheckbox("CCTV", _cctv, (v) => setState(() => _cctv = v!)),
                              _buildCheckbox("Security Guard", _securityGuard, (v) => setState(() => _securityGuard = v!)),
                              _buildCheckbox("Sprinkler System", _sprinklers, (v) => setState(() => _sprinklers = v!)),
                            ],
                          ),
                          const SizedBox(height: 48),

                          Center(
                            child: ElevatedButton(
                              onPressed: _submitForm,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              child: const Text("Save & Next"),
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
                // Right Pane: Upload
                Expanded(
                  flex: 1,
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("Document Upload (AUTO MODE)", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 48.0),
                            child: Text(
                              "Upload a Google Forms Property PDF to automatically extract and fill the form fields.",
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                          const SizedBox(height: 48),
                          InkWell(
                            onTap: _pickAndExtractFile,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: 400,
                              height: 200,
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.withOpacity(0.3)),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.cloud_upload, size: 64, color: Theme.of(context).colorScheme.primary),
                                  const SizedBox(height: 16),
                                  Text(
                                    _selectedFile != null ? _selectedFile!.name : "Click to Upload PDF",
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          )
                        ],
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false}) {
    return TextField(
      controller: controller,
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
    // If the value is not in items, set it to null to prevent assertion error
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

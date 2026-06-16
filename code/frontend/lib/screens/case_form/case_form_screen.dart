import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/api_service.dart';
import '../dashboard/dashboard_screen.dart';

class CaseFormScreen extends StatefulWidget {
  const CaseFormScreen({Key? key}) : super(key: key);

  @override
  State<CaseFormScreen> createState() => _CaseFormScreenState();
}

class _CaseFormScreenState extends State<CaseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Personal Details
  final _fullNameController = TextEditingController();
  final _dobController = TextEditingController();
  final _genderController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  
  // Identity Details
  String _idType = 'Aadhaar';
  final _idNumberController = TextEditingController();
  
  // Address Details
  final _addr1Controller = TextEditingController();
  final _addr2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _pincodeController = TextEditingController();

  String? _selectedFileName;
  PlatformFile? _selectedFile;

  @override
  void dispose() {
    _fullNameController.dispose();
    _dobController.dispose();
    _genderController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _idNumberController.dispose();
    _addr1Controller.dispose();
    _addr2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _pickFileAndExtract() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );

    if (result != null) {
      setState(() {
        _selectedFile = result.files.single;
        _selectedFileName = _selectedFile!.name;
      });

      // Call extraction
      if (!mounted) return;
      final api = Provider.of<ApiService>(context, listen: false);
      final extractedData = await api.extractDocumentData(_selectedFile!);
      
      if (extractedData != null) {
        setState(() {
          _fullNameController.text = extractedData['name'] ?? '';
          _dobController.text = extractedData['dob'] ?? '';
          _genderController.text = extractedData['gender'] ?? '';
          if (extractedData['id_type'] != null && ['Aadhaar', 'PAN', 'Passport', 'Driving License'].contains(extractedData['id_type'])) {
            _idType = extractedData['id_type'];
          }
          _idNumberController.text = extractedData['id_number'] ?? '';
          _addr1Controller.text = extractedData['address_line_1'] ?? extractedData['address'] ?? '';
          _addr2Controller.text = extractedData['address_line_2'] ?? '';
          _cityController.text = extractedData['city'] ?? '';
          _stateController.text = extractedData['state'] ?? '';
          _pincodeController.text = extractedData['pincode'] ?? '';
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Data extracted successfully! Please verify."),
            backgroundColor: Colors.green,
          ));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Failed to extract data. Please fill manually."),
            backgroundColor: Colors.orange,
          ));
        }
      }
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final api = Provider.of<ApiService>(context, listen: false);
      
      final profileData = {
        'full_name': _fullNameController.text,
        'dob': _dobController.text,
        'gender': _genderController.text,
        'phone_number': _phoneController.text,
        'email': _emailController.text,
        'id_type': _idType,
        'id_number': _idNumberController.text,
        'address_line_1': _addr1Controller.text,
        'address_line_2': _addr2Controller.text,
        'city': _cityController.text,
        'state': _stateController.text,
        'pincode': _pincodeController.text,
        'profile_doc_url': _selectedFileName,
      };

      final caseId = await api.createCase(profileData);

      if (caseId != null) {
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<ApiService>().isLoading;
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 800;

    Widget leftPane = Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Personal Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            _buildTextField(controller: _fullNameController, label: 'Full Name', icon: Icons.person),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildTextField(controller: _dobController, label: 'Date of Birth (YYYY-MM-DD)', icon: Icons.calendar_today)),
                const SizedBox(width: 16),
                Expanded(child: _buildTextField(controller: _genderController, label: 'Gender', icon: Icons.people)),
              ],
            ),
            const SizedBox(height: 32),
            const Text("Identity Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _idType,
                    dropdownColor: const Color(0xFF1E1E2C),
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration('ID Type', Icons.badge),
                    items: ['Aadhaar', 'PAN', 'Passport', 'Driving License'].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        _idType = newValue!;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: _buildTextField(controller: _idNumberController, label: 'ID Number', icon: Icons.numbers)),
              ],
            ),
            const SizedBox(height: 32),
            const Text("Address Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            _buildTextField(controller: _addr1Controller, label: 'Address Line 1', icon: Icons.home),
            const SizedBox(height: 16),
            _buildTextField(controller: _addr2Controller, label: 'Address Line 2', icon: Icons.home_work),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildTextField(controller: _cityController, label: 'City', icon: Icons.location_city)),
                const SizedBox(width: 16),
                Expanded(child: _buildTextField(controller: _stateController, label: 'State', icon: Icons.map)),
                const SizedBox(width: 16),
                Expanded(child: _buildTextField(controller: _pincodeController, label: 'Pincode', icon: Icons.pin_drop)),
              ],
            ),
            const SizedBox(height: 32),
            const Text("Contact Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildTextField(controller: _phoneController, label: 'Phone Number', icon: Icons.phone)),
                const SizedBox(width: 16),
                Expanded(child: _buildTextField(controller: _emailController, label: 'Email Address', icon: Icons.email)),
              ],
            ),
            const SizedBox(height: 40),
            Center(
              child: ElevatedButton(
                onPressed: isLoading ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 60),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                child: const Text('Save & Next', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );

    Widget rightPane = Container(
      decoration: const BoxDecoration(
        color: Color(0xFF151520),
        border: Border(left: BorderSide(color: Colors.white10, width: 2)),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Document Upload (AUTO MODE)",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                "Upload an Aadhaar, PAN, Passport or Driving License to automatically extract and fill the form fields.",
                style: TextStyle(color: Colors.grey, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              InkWell(
                onTap: isLoading ? null : _pickFileAndExtract,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E2C),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.5), width: 2),
                    boxShadow: [
                      BoxShadow(color: Theme.of(context).colorScheme.primary.withOpacity(0.2), blurRadius: 30, spreadRadius: -5),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.cloud_upload_outlined, size: 80, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 24),
                      Text(
                        _selectedFileName ?? 'Drag & Drop or Click to Browse',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          color: _selectedFileName != null ? Colors.white : Colors.grey.shade400,
                          fontWeight: _selectedFileName != null ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      if (isLoading)
                         const Padding(
                           padding: EdgeInsets.only(top: 20.0),
                           child: CircularProgressIndicator(),
                         )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F16),
      appBar: AppBar(
        title: const Text('Create New Case - Stage 1 (Profile)'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: isDesktop
          ? Row(
              children: [
                Expanded(flex: 3, child: leftPane),
                Expanded(flex: 2, child: rightPane),
              ],
            )
          : Stack(
              children: [
                Column(
                  children: [
                    Expanded(child: rightPane),
                    Expanded(flex: 2, child: leftPane),
                  ],
                ),
                if (isLoading)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
              ],
            ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.grey),
      prefixIcon: Icon(icon, color: Colors.grey.shade400),
      filled: true,
      fillColor: const Color(0xFF1E1E2C),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
      decoration: _inputDecoration(label, icon),
    );
  }
}

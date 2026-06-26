import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/api_service.dart';
import '../../services/theme_service.dart';
import '../../widgets/tech_grid_background.dart';
import 'case_creation_loading_screen.dart';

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

      // Start future
      final caseCreationFuture = api.createCase(profileData);

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CaseCreationLoadingScreen(
            caseCreationFuture: caseCreationFuture,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLoading = context.watch<ApiService>().isLoading;
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 960;

    Widget formPane = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Personal Details",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 16),
          _buildTextField(controller: _fullNameController, label: 'Full Name', icon: Icons.person),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _dobController,
                  label: 'Date of Birth (YYYY-MM-DD)',
                  icon: Icons.calendar_today,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _genderController,
                  label: 'Gender',
                  icon: Icons.people,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            "Identity Details",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _idType,
                  dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 13),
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
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _idNumberController,
                  label: 'ID Number',
                  icon: Icons.numbers,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            "Address Details",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 16),
          _buildTextField(controller: _addr1Controller, label: 'Address Line 1', icon: Icons.home),
          const SizedBox(height: 12),
          _buildTextField(controller: _addr2Controller, label: 'Address Line 2', icon: Icons.home_work),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _cityController,
                  label: 'City',
                  icon: Icons.location_city,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _stateController,
                  label: 'State',
                  icon: Icons.map,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _pincodeController,
                  label: 'Pincode',
                  icon: Icons.pin_drop,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            "Contact Details",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  icon: Icons.phone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _emailController,
                  label: 'Email Address',
                  icon: Icons.email,
                ),
              ),
            ],
          ),
          const SizedBox(height: 36),
          Center(
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isLoading ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? Colors.white : Colors.black,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: isDark ? Colors.white : Colors.black,
                      width: 1.5,
                    ),
                  ),
                ),
                child: isLoading
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      )
                    : const Text(
                        'SAVE & NEXT',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                      ),
              ),
            ),
          ),
        ],
      ),
    );

    Widget uploadPane = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Document Upload (AUTO MODE)",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.8,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          "Upload an Aadhaar, PAN, Passport or Driving License to automatically extract and fill the form fields.",
          style: TextStyle(
            color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
            fontSize: 13,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        InkWell(
          onTap: isLoading ? null : _pickFileAndExtract,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF121212) : const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
                width: 1.5,
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 64,
                  color: isDark ? Colors.white : Colors.black,
                ),
                const SizedBox(height: 16),
                Text(
                  _selectedFileName ?? 'Drag & Drop or Click to Browse',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: _selectedFileName != null
                        ? (isDark ? Colors.white : Colors.black)
                        : (isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A)),
                    fontWeight: _selectedFileName != null ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 20.0),
                    child: SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 100,
        leading: Row(
          children: [
            const SizedBox(width: 16),
            Icon(
              Icons.trending_up,
              size: 22,
              color: isDark ? Colors.white : Colors.black,
            ),
            const SizedBox(width: 6),
            Text(
              "AIUP",
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: 1.0,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
        title: Text(
          "CREATE NEW CASE PROFILE",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            letterSpacing: 1.5,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              themeService.isDarkMode ? Icons.brightness_2_outlined : Icons.wb_sunny_outlined,
              size: 20,
            ),
            onPressed: () => themeService.toggleTheme(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: TechGridBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back Button similar to Dashboard
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_back_ios_new,
                              size: 14,
                              color: isDark ? Colors.white70 : Colors.black87,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "BACK TO QUEUE",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                                color: isDark ? Colors.white70 : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Centered Card container for working area
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F0F10) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
                        width: 1.5,
                      ),
                      boxShadow: isDark
                          ? []
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              )
                            ],
                    ),
                    child: isDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 3, child: formPane),
                              const SizedBox(width: 48),
                              // Vertical divider
                              Container(
                                width: 1.5,
                                height: 600,
                                color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
                              ),
                              const SizedBox(width: 48),
                              Expanded(flex: 2, child: uploadPane),
                            ],
                          )
                        : Column(
                            children: [
                              uploadPane,
                              const SizedBox(height: 32),
                              Divider(
                                color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
                                thickness: 1.5,
                              ),
                              const SizedBox(height: 32),
                              formPane,
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        size: 16,
        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF4F4F5),
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
          width: 1.2,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
          width: 1.2,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isDark ? Colors.white : Colors.black,
          width: 1.8,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: controller,
      style: TextStyle(
        color: isDark ? Colors.white : Colors.black,
        fontSize: 13,
      ),
      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
      decoration: _inputDecoration(label, icon),
    );
  }
}

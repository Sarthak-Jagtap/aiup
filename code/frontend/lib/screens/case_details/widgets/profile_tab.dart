import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../models/case_model.dart';

class ProfileTab extends StatefulWidget {
  final CaseModel caseModel;
  final String activeTab; // "INPUT" or "OUTPUT"
  final VoidCallback onRefresh;

  const ProfileTab({
    Key? key,
    required this.caseModel,
    required this.activeTab,
    required this.onRefresh,
  }) : super(key: key);

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  // Form Controllers
  late TextEditingController _fullNameController;
  late TextEditingController _dobController;
  late TextEditingController _genderController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _idNumberController;
  late TextEditingController _addr1Controller;
  late TextEditingController _addr2Controller;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _pincodeController;
  late String _idType;

  @override
  void initState() {
    super.initState();
    final pd = widget.caseModel.profileDetails;
    _fullNameController = TextEditingController(text: pd?.fullName ?? '');
    _dobController = TextEditingController(text: pd?.dob ?? '');
    _genderController = TextEditingController(text: pd?.gender ?? '');
    _phoneController = TextEditingController(text: pd?.phoneNumber ?? '');
    _emailController = TextEditingController(text: pd?.email ?? '');
    _idType = pd?.idType ?? 'Aadhaar';
    _idNumberController = TextEditingController(text: pd?.idNumber ?? '');
    _addr1Controller = TextEditingController(text: pd?.addressLine1 ?? '');
    _addr2Controller = TextEditingController(text: pd?.addressLine2 ?? '');
    _cityController = TextEditingController(text: pd?.city ?? '');
    _stateController = TextEditingController(text: pd?.state ?? '');
    _pincodeController = TextEditingController(text: pd?.pincode ?? '');
  }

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

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: widget.activeTab == "INPUT" ? _buildInputView() : _buildOutputView(),
      ),
    );
  }

  Widget _buildInputView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pd = widget.caseModel.profileDetails;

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 800;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _buildFormFields(isDark),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 2,
                      child: _buildUploadArea(isDark, pd),
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFormFields(isDark),
                    const SizedBox(height: 32),
                    _buildUploadArea(isDark, pd),
                  ],
                ),
              const SizedBox(height: 24),
              const Divider(height: 24),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  "Profile details are finalized during case creation and cannot be modified.",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white54 : Colors.black87,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFormFields(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Personal Details Section
        Text(
          "Personal Details",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        _buildTextField("Full Name", _fullNameController, Icons.person),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField("Date of Birth (YYYY-MM-DD)", _dobController, Icons.calendar_today)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("Gender", _genderController, Icons.wc)),
          ],
        ),
        const SizedBox(height: 24),
        
        // Identity Details Section
        Text(
          "Identity Details",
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
              child: DropdownButtonFormField<String>(
                value: _idType,
                dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13),
                decoration: _inputDecoration('ID Type', Icons.badge),
                onChanged: null, // Disabled
                items: ['Aadhaar', 'PAN', 'Passport', 'Driving License'].map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("ID Number", _idNumberController, Icons.numbers)),
          ],
        ),
        const SizedBox(height: 24),
        
        // Address Details Section
        Text(
          "Address Details",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        _buildTextField("Address Line 1", _addr1Controller, Icons.home),
        const SizedBox(height: 12),
        _buildTextField("Address Line 2", _addr2Controller, Icons.home_work),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField("City", _cityController, Icons.location_city)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("State", _stateController, Icons.map)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("Pincode", _pincodeController, Icons.pin_drop)),
          ],
        ),
        const SizedBox(height: 24),
        
        // Contact Details Section
        Text(
          "Contact Details",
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
            Expanded(child: _buildTextField("Phone Number", _phoneController, Icons.phone)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField("Email Address", _emailController, Icons.email)),
          ],
        ),
      ],
    );
  }

  Widget _buildUploadArea(bool isDark, ProfileDetails? pd) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            "Document Upload (AUTO MODE)",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : Colors.black,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            "Upload an Aadhaar, PAN, Passport or Driving License to automatically extract and fill the form fields.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white54 : Colors.black54,
            ),
          ),
        ),
        const SizedBox(height: 24),
        
        // Dotted upload area card
        CustomPaint(
          painter: DashedBorderPainter(
            color: isDark ? const Color(0xFF27272A) : const Color(0xFFCBD5E1),
          ),
          child: Container(
            width: double.infinity,
            height: 220,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131314) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: pd?.profileDocUrl != null && pd!.profileDocUrl!.isNotEmpty
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 44,
                        color: isDark ? Colors.white60 : Colors.black87,
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Text(
                          pd.profileDocUrl!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white70 : Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () {}, // View action
                        icon: const Icon(Icons.remove_red_eye_outlined, size: 14),
                        label: const Text("VIEW DOCUMENT", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? Colors.white : Colors.black,
                          side: BorderSide(color: isDark ? Colors.white30 : Colors.black87),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                      )
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_upload_outlined,
                        size: 48,
                        color: isDark ? Colors.white24 : Colors.black26,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "No Document Uploaded",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildOutputView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pd = widget.caseModel.profileDetails;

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 800;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Profile Extraction Report",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : Colors.black,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.verified, color: Colors.green, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        "OCR VERIFIED",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.greenAccent : const Color(0xFF15803D), // solid high contrast green
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _buildDetailsList(pd),
                    ),
                    if (pd?.profileDocUrl != null && pd!.profileDocUrl!.isNotEmpty) ...[
                      const SizedBox(width: 32),
                      Expanded(
                        flex: 2,
                        child: _buildOutputDocView(isDark, pd.profileDocUrl!),
                      ),
                    ],
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetailsList(pd),
                    if (pd?.profileDocUrl != null && pd!.profileDocUrl!.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      _buildOutputDocView(isDark, pd.profileDocUrl!),
                    ],
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailsList(ProfileDetails? pd) {
    return Column(
      children: [
        _buildDetailRow("Full Name", pd?.fullName ?? 'N/A', Icons.person),
        _buildDetailRow("Date of Birth", pd?.dob ?? 'N/A', Icons.calendar_today),
        _buildDetailRow("Gender", pd?.gender ?? 'N/A', Icons.wc),
        _buildDetailRow("ID Reference", "${pd?.idType ?? 'ID'}: ${pd?.idNumber ?? 'N/A'}", Icons.badge),
        _buildDetailRow("Contact Info", "${pd?.phoneNumber ?? 'N/A'} • ${pd?.email ?? 'N/A'}", Icons.contact_mail),
        _buildDetailRow("Address", "${pd?.addressLine1 ?? ''}, ${pd?.addressLine2 ?? ''}, ${pd?.city ?? ''}, ${pd?.state ?? ''} - ${pd?.pincode ?? ''}", Icons.location_on),
      ],
    );
  }

  Widget _buildOutputDocView(bool isDark, String docUrl) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFFCBD5E1),
          width: 1.2,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.description_outlined,
              size: 48,
              color: isDark ? Colors.white54 : Colors.black87,
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                docUrl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white70 : Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.remove_red_eye_outlined, size: 14),
              label: const Text("VIEW DOCUMENT", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white : Colors.black,
                side: BorderSide(color: isDark ? Colors.white60 : Colors.black87),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: isDark ? Colors.white30 : Colors.black45),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white30 : Colors.black54, // Better contrast in light mode
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black, // Off-black contrast
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF4B5563), // grey-600 contrast in light mode
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        size: 16,
        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF4B5563),
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF8FAFC), // cleaner field fill
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFFCBD5E1),
          width: 1.2,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFFCBD5E1),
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

  Widget _buildTextField(String label, TextEditingController controller, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: controller,
      readOnly: true, // Marked as read-only
      style: TextStyle(
        color: isDark ? Colors.white70 : Colors.black87, // High contrast text in light mode
        fontSize: 13,
      ),
      decoration: _inputDecoration(label, icon),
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

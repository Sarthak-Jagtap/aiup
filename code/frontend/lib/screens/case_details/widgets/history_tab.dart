import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../../models/case_model.dart';
import '../../../services/api_service.dart';
import '../../case_form/stage_processing_loading_screen.dart';

class HistoryTab extends StatefulWidget {
  final CaseModel caseModel;
  final String activeTab; // "INPUT" or "OUTPUT"
  final VoidCallback onRefresh;

  const HistoryTab({
    Key? key,
    required this.caseModel,
    required this.activeTab,
    required this.onRefresh,
  }) : super(key: key);

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  PlatformFile? _selectedFile;

  bool _hasPreviousClaims = false;
  List<Map<String, dynamic>> _claims = [];

  @override
  void initState() {
    super.initState();
    final hist = widget.caseModel.historyDetails;
    _hasPreviousClaims = hist?.hasPreviousClaims ?? false;
    _claims = [];
    if (hist?.claims != null) {
      for (var claim in hist!.claims) {
        _claims.add({
          'claim_number': claim.claimNumber ?? (_claims.length + 1),
          'claim_date': claim.claimDate ?? '',
          'claim_amount': claim.claimAmount?.toString() ?? '',
          'claim_reason': claim.claimReason ?? 'Fire Damage',
          'claim_description': claim.claimDescription ?? '',
          'claim_status': claim.claimStatus ?? 'Pending',
        });
      }
    }
  }

  void _addClaim() {
    setState(() {
      _claims.add({
        'claim_number': _claims.length + 1,
        'claim_date': '',
        'claim_amount': '',
        'claim_reason': 'Fire Damage',
        'claim_description': '',
        'claim_status': 'Pending',
      });
    });
  }

  void _removeClaim(int index) {
    setState(() {
      _claims.removeAt(index);
      for (int i = 0; i < _claims.length; i++) {
        _claims[i]['claim_number'] = i + 1;
      }
    });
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
      final extractedData = await api.extractHistoryData(_selectedFile!);

      if (extractedData != null) {
        setState(() {
          _hasPreviousClaims = extractedData['has_previous_claims'] ?? false;
          _claims = [];
          if (extractedData['claims'] != null) {
            for (var claim in extractedData['claims']) {
              _claims.add({
                'claim_number': claim['claim_number'],
                'claim_date': claim['claim_date']?.toString() ?? '',
                'claim_amount': claim['claim_amount']?.toString() ?? '',
                'claim_reason': claim['claim_reason'] ?? 'Fire Damage',
                'claim_description': claim['claim_description'] ?? '',
                'claim_status': claim['claim_status'] ?? 'Pending',
              });
            }
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('History data extracted successfully!'), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to extract data.'), backgroundColor: Colors.red));
      }
      
      setState(() => _isLoading = false);
    }
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    double totalAmount = 0.0;
    List<Map<String, dynamic>> finalClaims = [];
    
    if (_hasPreviousClaims) {
      for (var claim in _claims) {
        double amt = double.tryParse(claim['claim_amount'].toString()) ?? 0.0;
        totalAmount += amt;
        finalClaims.add({
          'claim_number': claim['claim_number'],
          'claim_date': claim['claim_date'],
          'claim_amount': amt,
          'claim_reason': claim['claim_reason'],
          'claim_description': claim['claim_description'],
          'claim_status': claim['claim_status'],
        });
      }
    }

    final data = {
      "has_previous_claims": _hasPreviousClaims,
      "total_claims": _hasPreviousClaims ? finalClaims.length : 0,
      "total_claim_amount": totalAmount,
      "claims": finalClaims,
    };

    final api = Provider.of<ApiService>(context, listen: false);
    final future = () async {
      bool ok = await api.submitHistoryDetails(widget.caseModel.id, data);
      if (ok) {
        await api.analyzeCase(widget.caseModel.id, isFinal: true);
        return true;
      }
      return false;
    }();

    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StageProcessingLoadingScreen(
          processingFuture: future,
          stageTitle: "Processing Claims History",
          loadingTexts: const [
            "Uploading prior claims records...",
            "Validating claim events timeline...",
            "Cross-referencing exposure metrics...",
            "Re-calculating risk adjustment ratios..."
          ],
          successText: "Done! Claims history updated successfully.",
          errorText: "Failed to save history details. Please try again.",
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
        constraints: const BoxConstraints(maxWidth: 1100),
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
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            title: Text(
              "Applicant Has Previous Insurance Claims",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            activeColor: isDark ? Colors.white : Colors.black,
            activeTrackColor: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
            inactiveThumbColor: Colors.grey,
            inactiveTrackColor: isDark ? const Color(0xFF0F0F10) : const Color(0xFFE4E4E7),
            value: _hasPreviousClaims,
            onChanged: (val) {
              setState(() {
                _hasPreviousClaims = val;
                if (val && _claims.isEmpty) {
                  _addClaim();
                }
              });
            },
            contentPadding: EdgeInsets.zero,
          ),
        ),
        if (_hasPreviousClaims) ...[
          const Divider(height: 32),
          ..._claims.asMap().entries.map((entry) {
            int idx = entry.key;
            var claim = entry.value;
            return _buildClaimFormItem(idx, claim);
          }),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton.icon(
              onPressed: _addClaim,
              icon: const Icon(Icons.add),
              label: const Text("ADD CLAIM INCIDENT"),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white : Colors.black,
                side: BorderSide(color: isDark ? Colors.white60 : Colors.black87, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _submitForm,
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
            child: Text(
              _hasPreviousClaims
                  ? "SAVE CLAIMS & CALCULATE RISK ADJUSTMENTS"
                  : "CONFIRM ZERO CLAIMS & CONTINUE",
              style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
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
          "Claims History OCR Scan",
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
            "Upload Claims Statement / Loss Ledger PDF for Auto-Extraction.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
        ),
        const SizedBox(height: 32),
        InkWell(
          onTap: _pickAndExtractFile,
          borderRadius: BorderRadius.circular(8),
          child: CustomPaint(
            painter: DashedBorderPainter(
              color: isDark ? const Color(0xFF27272A) : Colors.black87,
            ),
            child: Container(
              width: 280,
              height: 180,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131314) : Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 36, color: isDark ? Colors.white70 : Colors.black87),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      _selectedFile?.name ?? "Upload Prior Claims Statement",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClaimFormItem(int idx, Map<String, dynamic> claim) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : Colors.black,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "CLAIM #${claim['claim_number']}",
                style: TextStyle(
                  fontWeight: FontWeight.w900, 
                  fontSize: 13,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                onPressed: () => _removeClaim(idx),
              )
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: claim['claim_date'],
                  decoration: _inputDecoration("Claim Date (YYYY-MM-DD)", Icons.calendar_today),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                  validator: (v) => v == null || v.isEmpty ? "Required" : null,
                  onChanged: (v) => claim['claim_date'] = v,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  initialValue: claim['claim_amount'],
                  decoration: _inputDecoration("Claim Amount (₹)", Icons.currency_rupee),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) => v == null || v.isEmpty ? "Required" : null,
                  onChanged: (v) => claim['claim_amount'] = v,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: claim['claim_reason'],
                  dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black, 
                    fontSize: 14,
                    fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
                  ),
                  decoration: _inputDecoration("Reason", Icons.label),
                  items: (() {
                    List<String> opts = ['Fire Damage', 'Water Leakage', 'Theft', 'Storm Damage', 'Electrical Damage', 'Other'];
                    if (claim['claim_reason'] != null && !opts.contains(claim['claim_reason'])) {
                      opts.add(claim['claim_reason']);
                    }
                    return opts.map((String val) => DropdownMenuItem<String>(value: val, child: Text(val))).toList();
                  })(),
                  onChanged: (v) => setState(() => claim['claim_reason'] = v),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: claim['claim_status'],
                  dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black, 
                    fontSize: 14,
                    fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
                  ),
                  decoration: _inputDecoration("Status", Icons.analytics),
                  items: (() {
                    List<String> opts = ['Approved', 'Rejected', 'Pending', 'Settled'];
                    if (claim['claim_status'] != null && !opts.contains(claim['claim_status'])) {
                      opts.add(claim['claim_status']);
                    }
                    return opts.map((String val) => DropdownMenuItem<String>(value: val, child: Text(val))).toList();
                  })(),
                  onChanged: (v) => setState(() => claim['claim_status'] = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: claim['claim_description'],
            decoration: _inputDecoration("Incident Description / Notes", Icons.notes),
            maxLines: 2,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isDark ? FontWeight.normal : FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
            onChanged: (v) => claim['claim_description'] = v,
          ),
        ],
      ),
    );
  }

  Widget _buildOutputView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hist = widget.caseModel.historyDetails;

    if (hist == null) {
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
          child: Text("No claim history details found. Please complete the Input Form."),
        ),
      );
    }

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Loss History Report",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : Colors.black,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  "Claims Declared",
                  "${hist.totalClaims}",
                  hist.hasPreviousClaims ? Colors.orange : Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  "Total Claims Incurred",
                  "₹${hist.totalClaimAmount.toStringAsFixed(2)}",
                  hist.totalClaimAmount > 0 ? Colors.redAccent : Colors.green,
                ),
              ),
            ],
          ),
          if (hist.claims.isNotEmpty) ...[
            const SizedBox(height: 28),
            const Text(
              "INCIDENT TIMELINE:",
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: hist.claims.length,
              itemBuilder: (ctx, index) {
                final claim = hist.claims[index];
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF18181B) : const Color(0xFFF9F9FB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${claim.claimReason} • ${claim.claimDate}",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            claim.claimDescription ?? "No description",
                            style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black54),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            "₹${claim.claimAmount?.toStringAsFixed(2) ?? '0.00'}",
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getStatusColor(claim.claimStatus).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              (claim.claimStatus ?? "Pending").toUpperCase(),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: _getStatusColor(claim.claimStatus),
                              ),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                );
              },
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color accentColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'settled':
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.amber;
      case 'rejected':
        return Colors.redAccent;
      default:
        return Colors.blue;
    }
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
        size: 16,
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

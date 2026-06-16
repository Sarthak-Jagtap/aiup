import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/api_service.dart';
import '../case_details/case_progress_header.dart';

class HistoryFormScreen extends StatefulWidget {
  final String caseId;

  const HistoryFormScreen({super.key, required this.caseId});

  @override
  State<HistoryFormScreen> createState() => _HistoryFormScreenState();
}

class _HistoryFormScreenState extends State<HistoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  PlatformFile? _selectedFile;

  bool _hasPreviousClaims = false;
  List<Map<String, dynamic>> _claims = [];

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

  Future<void> _pickAndExtractFile() async {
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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('History Data Extracted Successfully!'), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to extract data. (Gemini may not be configured)'), backgroundColor: Colors.red));
      }
      
      setState(() => _isLoading = false);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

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
    bool success = await api.submitHistoryDetails(widget.caseId, data);
    
    if (success) {
      await api.analyzeCase(widget.caseId, isFinal: true);
    }
    
    setState(() => _isLoading = false);
    if (success) {
      if (mounted) Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save history details.'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Stage 3: Claims History")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CaseProgressHeader(currentStage: 3),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Claims History", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                                  const Divider(height: 32),
                                  SwitchListTile(
                                    title: const Text("Has Previous Insurance Claims?"),
                                    value: _hasPreviousClaims,
                                    onChanged: (val) {
                                      setState(() {
                                        _hasPreviousClaims = val;
                                        if (val && _claims.isEmpty) {
                                          _addClaim();
                                        }
                                      });
                                    },
                                  ),
                                  if (_hasPreviousClaims) ...[
                                    const SizedBox(height: 16),
                                    ..._claims.asMap().entries.map((entry) {
                                      int idx = entry.key;
                                      var claim = entry.value;
                                      return _buildClaimForm(idx, claim);
                                    }),
                                    const SizedBox(height: 16),
                                    Center(
                                      child: OutlinedButton.icon(
                                        onPressed: _addClaim,
                                        icon: const Icon(Icons.add),
                                        label: const Text("Add Another Claim"),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 32),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 50,
                                    child: ElevatedButton(
                                      onPressed: _submitForm,
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                                      child: const Text("Save & Analyze", style: TextStyle(fontSize: 16)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 2,
                        child: InkWell(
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
                                const Text("Auto-Extract History", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                const SizedBox(height: 8),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                                  child: Text("Upload previous policy or claim settlement report (PDF/Image)", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _selectedFile != null ? _selectedFile!.name : "Click to Upload",
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildClaimForm(int index, Map<String, dynamic> claim) {
    return Card(
      color: Colors.grey.withOpacity(0.05),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Claim #${claim['claim_number']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _removeClaim(index),
                ),
              ],
            ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: claim['claim_date'],
                    decoration: const InputDecoration(labelText: "Claim Date (DD-MM-YYYY)"),
                    onChanged: (val) => claim['claim_date'] = val,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    initialValue: claim['claim_amount'],
                    decoration: const InputDecoration(labelText: "Claim Amount (Integer only)"),
                    keyboardType: TextInputType.number,
                    onChanged: (val) => claim['claim_amount'] = val,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: claim['claim_reason'],
                    decoration: const InputDecoration(labelText: "Claim Reason"),
                    items: ['Fire Damage', 'Water Leakage', 'Theft', 'Storm Damage', 'Electrical Damage', 'Other'].map((String val) {
                      return DropdownMenuItem(value: val, child: Text(val));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => claim['claim_reason'] = val);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: claim['claim_status'],
                    decoration: const InputDecoration(labelText: "Claim Status"),
                    items: ['Approved', 'Rejected', 'Pending', 'Settled'].map((String val) {
                      return DropdownMenuItem(value: val, child: Text(val));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => claim['claim_status'] = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: claim['claim_description'],
              decoration: const InputDecoration(labelText: "Description"),
              maxLines: 2,
              onChanged: (val) => claim['claim_description'] = val,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../models/case_model.dart';
import '../../widgets/custom_loader.dart';

class FinalAnalysisScreen extends StatefulWidget {
  final String caseId;

  const FinalAnalysisScreen({Key? key, required this.caseId}) : super(key: key);

  @override
  State<FinalAnalysisScreen> createState() => _FinalAnalysisScreenState();
}

class _FinalAnalysisScreenState extends State<FinalAnalysisScreen> {
  bool _isLoading = true;
  CaseModel? _case;
  List<dynamic> _findings = [];
  List<dynamic> _recommendations = [];

  String? _finalVerdict;
  final _manualAdjustmentController = TextEditingController(text: "0");
  final _overrideReasonController = TextEditingController();
  final _notesController = TextEditingController();

  final List<String> _verdictOptions = [
    "Approved",
    "Approved With Conditions",
    "Rejected",
    "Reinspection Required",
    "Pending Review",
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchData();
    });
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    final api = Provider.of<ApiService>(context, listen: false);
    final reportData = await api.fetchFullReport(widget.caseId);

    if (mounted && reportData != null) {
      setState(() {
        _case = CaseModel.fromJson(reportData['case']);
        _findings = reportData['findings'] ?? [];
        _recommendations = reportData['recommendations'] ?? [];

        final fa = _case!.finalAnalysis;
        if (fa != null) {
          if (_finalVerdict == null && fa.finalVerdict != null) {
            if (_verdictOptions.contains(fa.finalVerdict)) {
              _finalVerdict = fa.finalVerdict;
            } else {
              _finalVerdict = "Pending Review";
            }
          }
          _manualAdjustmentController.text =
              fa.manualAdjustment?.toString() ?? "0";
          _overrideReasonController.text = fa.overrideReason ?? "";
          _notesController.text = fa.underwriterNotes ?? "";
        } else {
          _finalVerdict = "Pending Review";
        }

        _isLoading = false;
      });
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _saveFinalAnalysis() async {
    double adj = double.tryParse(_manualAdjustmentController.text) ?? 0.0;
    if (adj != 0 && _overrideReasonController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Override Reason is mandatory when making manual adjustments.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final data = {
      "final_verdict": _finalVerdict ?? "Pending Review",
      "underwriter_notes": _notesController.text,
      "manual_adjustment": adj,
      "override_reason": _overrideReasonController.text,
    };

    final api = Provider.of<ApiService>(context, listen: false);
    bool success = await api.saveFinalAnalysis(widget.caseId, data);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Final Analysis Saved.'),
          backgroundColor: Colors.green,
        ),
      );
      _fetchData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save analysis.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _closeCase() async {
    final fa = _case?.finalAnalysis;
    if (fa == null || fa.finalVerdict == "Pending Review") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please save a Final Verdict before closing.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (fa.generatedReportPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please generate the Final Report PDF before closing.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final api = Provider.of<ApiService>(context, listen: false);
    bool success = await api.closeCase(widget.caseId);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Case Closed Successfully.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context); // Go back to details
    }
  }

  void _generateReport() async {
    final api = Provider.of<ApiService>(context, listen: false);
    await api.generateReport(widget.caseId);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Report Generated and Downloaded.'),
        backgroundColor: Colors.green,
      ),
    );
    _fetchData(); // refresh to show report path
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CustomLoader()));
    }

    if (_case == null) {
      return const Scaffold(
        body: Center(child: Text("Failed to load final analysis")),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text("Stage 5: Final Underwriting Analysis"),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Pane
            Expanded(flex: 3, child: _buildLeftPane()),
            const SizedBox(width: 24),
            // Right Pane
            Expanded(flex: 2, child: _buildRightPane()),
          ],
        ),
      ),
    );
  }

  Widget _buildLeftPane() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle("Underwriting Findings"),
        if (_findings.isEmpty)
          const Text(
            "No major risk findings detected.",
            style: TextStyle(color: Colors.grey),
          ),
        ..._findings.map((finding) => _buildFindingCard(finding)).toList(),

        const SizedBox(height: 32),
        _buildSectionTitle("Editable Underwriter Controls"),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                value: _finalVerdict,
                decoration: const InputDecoration(
                  labelText: "Final Decision",
                  border: OutlineInputBorder(),
                ),
                items: _verdictOptions
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (val) => setState(() => _finalVerdict = val),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _manualAdjustmentController,
                decoration: const InputDecoration(
                  labelText: "Manual Premium Adjustment (₹)",
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _overrideReasonController,
                decoration: const InputDecoration(
                  labelText: "Override Reason (Required if adjusted)",
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: "Underwriter Notes",
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _case!.status == "Closed"
                      ? null
                      : _saveFinalAnalysis,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text("Save Underwriting Decision"),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFindingCard(dynamic finding) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          Icons.warning,
          color: finding['finding_severity'] == 'High'
              ? Colors.red
              : Colors.orange,
        ),
        title: Text(
          finding['finding_title'],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(finding['finding_description']),
        trailing: Text(
          finding['impact_on_premium'],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
      ),
    );
  }

  Widget _buildRightPane() {
    final fa = _case!.finalAnalysis;
    if (fa == null) {
      return const Center(child: Text("Final Analysis Data Unavailable"));
    }

    Color riskColor = Colors.green;
    if (fa.riskCategory == "Medium") riskColor = Colors.orange;
    if (fa.riskCategory == "High") riskColor = Colors.red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle("Final Risk Analysis"),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: riskColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: riskColor.withOpacity(0.5), width: 2),
          ),
          child: Column(
            children: [
              _buildRiskMetric("Final Risk Score", "${fa.finalRiskScore}/100"),
              const Divider(),
              _buildRiskMetric("Risk Category", fa.riskCategory ?? "Unknown"),
              const Divider(),
              _buildRiskMetric(
                "Approval Probability",
                "${fa.approvalProbability}%",
              ),
              const Divider(),
              _buildRiskMetric("Fraud Probability", "${fa.fraudProbability}%"),
            ],
          ),
        ),

        const SizedBox(height: 32),
        _buildSectionTitle("Premium Comparison"),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              _buildPremiumRow("Stage 2: Base", fa.basePremium, null),
              const Divider(),
              _buildPremiumRow(
                "Stage 3: Claims Adj.",
                fa.claimsAdjustedPremium,
                fa.basePremium,
              ),
              const Divider(),
              _buildPremiumRow(
                "Stage 4: Inspect Adj.",
                fa.inspectionAdjustedPremium,
                fa.claimsAdjustedPremium,
              ),
              const Divider(),
              _buildPremiumRow(
                "Stage 5: Final",
                fa.finalPremium,
                fa.inspectionAdjustedPremium,
                isBold: true,
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),
        _buildSectionTitle("Recommendations"),
        if (_recommendations.isEmpty)
          const Text(
            "No AI recommendations.",
            style: TextStyle(color: Colors.grey),
          ),
        ..._recommendations
            .map((rec) => _buildRecommendationCard(rec))
            .toList(),

        const SizedBox(height: 32),
        _buildSectionTitle("Case Actions"),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _case!.status == "Closed" ? null : _generateReport,
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text("Generate Final Report"),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.blueGrey,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        if (fa.generatedReportPath != null)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              "Report Ready (PDF Generated)",
              style: const TextStyle(color: Colors.green, fontSize: 12),
            ),
          ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _case!.status == "Closed" ? null : _closeCase,
            icon: const Icon(Icons.lock),
            label: const Text("Close Case"),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRiskMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumRow(
    String label,
    double? value,
    double? prevValue, {
    bool isBold = false,
  }) {
    double diff = 0;
    if (value != null && prevValue != null) diff = value - prevValue;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Row(
            children: [
              Text(
                "₹${value?.toStringAsFixed(2) ?? '0.00'}",
                style: TextStyle(
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                  fontSize: isBold ? 18 : 14,
                ),
              ),
              if (diff != 0) ...[
                const SizedBox(width: 8),
                Text(
                  diff > 0
                      ? "(+₹${diff.toStringAsFixed(0)})"
                      : "(-₹${diff.abs().toStringAsFixed(0)})",
                  style: TextStyle(
                    color: diff > 0 ? Colors.red : Colors.green,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationCard(dynamic rec) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  rec['recommendation_title'],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blueAccent,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  rec['priority_level'],
                  style: const TextStyle(
                    color: Colors.blueAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rec['recommendation_description'],
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            "Reason: ${rec['recommendation_reason']}",
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }
}

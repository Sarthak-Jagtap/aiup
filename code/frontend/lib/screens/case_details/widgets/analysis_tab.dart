import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/case_model.dart';
import '../../../services/api_service.dart';
import '../../case_form/stage_processing_loading_screen.dart';

class AnalysisTab extends StatefulWidget {
  final CaseModel caseModel;
  final String activeTab; // "INPUT" or "OUTPUT"
  final VoidCallback onRefresh;

  const AnalysisTab({
    Key? key,
    required this.caseModel,
    required this.activeTab,
    required this.onRefresh,
  }) : super(key: key);

  @override
  State<AnalysisTab> createState() => _AnalysisTabState();
}

class _AnalysisTabState extends State<AnalysisTab> {
  bool _isLoadingReport = false;
  List<dynamic> _findings = [];
  List<dynamic> _recommendations = [];
  
  String? _finalVerdict;
  late TextEditingController _manualAdjustmentController;
  late TextEditingController _overrideReasonController;
  late TextEditingController _notesController;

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
    final fa = widget.caseModel.finalAnalysis;
    _manualAdjustmentController = TextEditingController(text: fa?.manualAdjustment?.toString() ?? "0");
    _overrideReasonController = TextEditingController(text: fa?.overrideReason ?? "");
    _notesController = TextEditingController(text: fa?.underwriterNotes ?? "");
    
    if (fa != null && fa.finalVerdict != null && _verdictOptions.contains(fa.finalVerdict)) {
      _finalVerdict = fa.finalVerdict;
    } else {
      _finalVerdict = "Pending Review";
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReportData();
    });
  }

  @override
  void dispose() {
    _manualAdjustmentController.dispose();
    _overrideReasonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadReportData() async {
    setState(() => _isLoadingReport = true);
    final api = Provider.of<ApiService>(context, listen: false);
    final reportData = await api.fetchFullReport(widget.caseModel.id);
    if (mounted && reportData != null) {
      setState(() {
        _findings = reportData['findings'] ?? [];
        _recommendations = reportData['recommendations'] ?? [];
      });
    }
    if (mounted) {
      setState(() => _isLoadingReport = false);
    }
  }

  void _runUnderwritingEngine() async {
    final api = Provider.of<ApiService>(context, listen: false);
    final future = () async {
      // Simulate final calculations and fetch full report
      final data = await api.fetchFullReport(widget.caseModel.id);
      if (data != null) {
        // Also save initial pending review analysis to unlock outputs
        final defaultData = {
          "final_verdict": "Pending Review",
          "underwriter_notes": "Engine assessment compiled automatically.",
          "manual_adjustment": 0.0,
          "override_reason": "",
        };
        await api.saveFinalAnalysis(widget.caseModel.id, defaultData);
        return true;
      }
      return false;
    }();

    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StageProcessingLoadingScreen(
          processingFuture: future,
          stageTitle: "Running Risk Engine",
          loadingTexts: const [
            "Initiating final risk aggregation...",
            "Evaluating policy underwriting guidelines...",
            "Compiling final risk scores...",
            "Formulating premium calculations..."
          ],
          successText: "Done! Underwriting recommendation completed.",
          errorText: "Failed to compile underwriting analysis. Try again.",
        ),
      ),
    );

    if (success == true) {
      widget.onRefresh();
      _loadReportData();
    }
  }

  void _saveFinalAnalysis() async {
    double adj = double.tryParse(_manualAdjustmentController.text) ?? 0.0;
    if (adj != 0 && _overrideReasonController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Override Reason is mandatory when making manual adjustments.'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }

    final data = {
      "final_verdict": _finalVerdict ?? "Pending Review",
      "underwriter_notes": _notesController.text,
      "manual_adjustment": adj,
      "override_reason": _overrideReasonController.text,
    };

    final api = Provider.of<ApiService>(context, listen: false);
    bool success = await api.saveFinalAnalysis(widget.caseModel.id, data);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Final Underwriting Analysis Saved.'),
        backgroundColor: Colors.green,
      ));
      widget.onRefresh();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Failed to save analysis.'),
        backgroundColor: Colors.redAccent,
      ));
    }
  }

  void _closeUnderwritingCase() async {
    final fa = widget.caseModel.finalAnalysis;
    if (fa == null || fa.finalVerdict == "Pending Review") {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select a final verdict (Approve/Reject) and Save first.'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }
    if (fa.generatedReportPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please generate the Final Report PDF before closing the case.'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }

    final api = Provider.of<ApiService>(context, listen: false);
    bool success = await api.closeCase(widget.caseModel.id);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Case finalized and Closed successfully!'),
        backgroundColor: Colors.green,
      ));
      widget.onRefresh();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Failed to close case.'),
        backgroundColor: Colors.redAccent,
      ));
    }
  }

  void _generateReportPDF() async {
    final api = Provider.of<ApiService>(context, listen: false);
    await api.generateReport(widget.caseModel.id);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Underwriting Report PDF generated and saved successfully.'),
      backgroundColor: Colors.green,
    ));
    widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.activeTab == "INPUT") {
      return _buildInputView();
    } else {
      return _buildOutputView();
    }
  }

  Widget _buildInputView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
      child: Center(
        child: Column(
          children: [
            Icon(Icons.analytics_outlined, size: 64, color: isDark ? Colors.white70 : Colors.black87),
            const SizedBox(height: 16),
            Text(
              "Underwriting Recommendations Engine",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Trigger this step to run safety calculations, claims adjustments, and compile final underwriting recommendations for policy approval.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white54 : Colors.black54,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _runUnderwritingEngine,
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
                child: const Text("RUN RISK EVALUATION ENGINE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutputView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fa = widget.caseModel.finalAnalysis;

    if (fa == null) {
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
          child: Text("No final recommendations generated. Run the Underwriting Engine first."),
        ),
      );
    }

    if (_isLoadingReport) {
      return Container(
        padding: const EdgeInsets.all(40),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Column(
      children: [
        // ML Assessment Panel
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F0F10) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "ML Scoring Outputs",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const Divider(height: 24),
                    _buildCalculatedRow("ML Risk Score", "${fa.finalRiskScore ?? 'N/A'}/100"),
                    _buildCalculatedRow("Calculated Category", fa.riskCategory ?? 'N/A'),
                    _buildCalculatedRow("Approval Probability", "${((fa.approvalProbability ?? 0.0) * 100).toStringAsFixed(1)}%"),
                    _buildCalculatedRow("Fraud Risk probability", "${((fa.fraudProbability ?? 0.0) * 100).toStringAsFixed(1)}%"),
                    _buildCalculatedRow("Final Recommendation", fa.finalVerdict ?? 'N/A'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F0F10) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Premium Adjustment calculations",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const Divider(height: 24),
                    _buildCalculatedRow("Base Policy Premium", "₹${fa.basePremium?.toStringAsFixed(2) ?? '0.00'}"),
                    _buildCalculatedRow("Claims Adjustments", "₹${fa.claimsAdjustedPremium?.toStringAsFixed(2) ?? '0.00'}"),
                    _buildCalculatedRow("Inspection Adjustments", "₹${fa.inspectionAdjustedPremium?.toStringAsFixed(2) ?? '0.00'}"),
                    _buildCalculatedRow("Final System Premium", "₹${fa.finalPremium?.toStringAsFixed(2) ?? '0.00'}"),
                    _buildCalculatedRow("Premium Delta", "₹${fa.premiumDelta?.toStringAsFixed(2) ?? '0.00'}", valueColor: Colors.amber),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_findings.isNotEmpty || _recommendations.isNotEmpty) ...[
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(28),
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F0F10) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_findings.isNotEmpty) ...[
                  Text(
                    "AI Underwriting Findings",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._findings.map((finding) => _buildFindingItem(finding, isDark)),
                ],
                if (_findings.isNotEmpty && _recommendations.isNotEmpty) const Divider(height: 32),
                if (_recommendations.isNotEmpty) ...[
                  Text(
                    "AI Mitigation Recommendations",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._recommendations.map((rec) => _buildRecommendationItem(rec, isDark)),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),

        // Underwriter Review & Override Controls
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
                "Underwriter Final Verdict & Premium Override",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                  letterSpacing: 0.5,
                ),
              ),
              const Divider(height: 32),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _finalVerdict,
                      dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 13),
                      decoration: _inputDecoration("Final Decision Verdict", Icons.gavel),
                      items: _verdictOptions.map((String val) {
                        return DropdownMenuItem<String>(value: val, child: Text(val));
                      }).toList(),
                      onChanged: (v) => setState(() => _finalVerdict = v),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _manualAdjustmentController,
                      decoration: _inputDecoration("Manual Premium Override Adjustment (₹)", Icons.edit),
                      style: const TextStyle(fontSize: 13),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _overrideReasonController,
                decoration: _inputDecoration("Override Reason (Mandatory if manual premium adjustment is not zero)", Icons.warning_amber),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: _inputDecoration("Underwriter Review Comments", Icons.notes),
                maxLines: 2,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _saveFinalAnalysis,
                        icon: const Icon(Icons.save),
                        label: const Text("SAVE ANALYSIS DECISION"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? Colors.white : Colors.black,
                          foregroundColor: isDark ? Colors.black : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: isDark ? Colors.white : Colors.black, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _generateReportPDF,
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text("GENERATE REPORT PDF"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? Colors.white : Colors.black,
                          side: BorderSide(color: isDark ? Colors.white60 : Colors.black87),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: widget.caseModel.status == "Closed" ? null : _closeUnderwritingCase,
                        icon: const Icon(Icons.check_circle),
                        label: const Text("CLOSE WORKFLOW"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (fa.generatedReportPath != null) ...[
                const SizedBox(height: 16),
                Text(
                  "DOWNLOADABLE REPORT: ${fa.generatedReportPath}",
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
      case 'critical':
        return Colors.redAccent;
      case 'medium':
      case 'warning':
        return Colors.amber;
      case 'low':
      case 'info':
      default:
        return Colors.green;
    }
  }

  Widget _buildFindingItem(dynamic findingData, bool isDark) {
    if (findingData is! Map) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Text(findingData.toString(), style: const TextStyle(fontSize: 14)),
      );
    }

    final map = findingData;
    final title = map['finding_title']?.toString() ?? 'Finding';
    final desc = map['finding_description']?.toString() ?? '';
    final severity = map['finding_severity']?.toString() ?? 'Low';
    final impact = map['impact_on_premium']?.toString() ?? '';

    final severityColor = _getSeverityColor(severity);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131314) : const Color(0xFFF9F9FB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: severityColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: severityColor.withOpacity(0.12),
                  border: Border.all(color: severityColor, width: 1.0),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  severity.toUpperCase(),
                  style: TextStyle(
                    color: severityColor,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              desc,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ],
          if (impact.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  "Premium Impact: ",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ),
                Text(
                  impact,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: impact.contains('-') ? Colors.green : Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecommendationItem(dynamic recData, bool isDark) {
    if (recData is! Map) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Text(recData.toString(), style: const TextStyle(fontSize: 14)),
      );
    }

    final map = recData;
    final title = map['recommendation_title']?.toString() ?? 'Recommendation';
    final desc = map['recommendation_description']?.toString() ?? '';
    final reason = map['recommendation_reason']?.toString() ?? '';
    final priority = map['priority_level']?.toString() ?? 'Low';

    final priorityColor = _getSeverityColor(priority);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131314) : const Color(0xFFF9F9FB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline, size: 18, color: Colors.green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: priorityColor.withOpacity(0.12),
                  border: Border.all(color: priorityColor, width: 1.0),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  priority.toUpperCase(),
                  style: TextStyle(
                    color: priorityColor,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              desc,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ],
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  "Reason: ",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ),
                Expanded(
                  child: Text(
                    reason,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCalculatedRow(String label, String value, {Color? valueColor}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black87)),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: valueColor ?? (isDark ? Colors.white : Colors.black),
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
        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
        fontSize: 12,
      ),
      prefixIcon: Icon(
        icon,
        size: 14,
        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF4F4F5),
      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
          width: 1.2,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
          width: 1.2,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(
          color: isDark ? Colors.white : Colors.black,
          width: 1.6,
        ),
      ),
    );
  }
}

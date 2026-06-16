import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../models/case_model.dart';
import '../../widgets/custom_loader.dart';
import '../property_form/property_form_screen.dart';
import '../history_form/history_form_screen.dart';
import '../inspection_form/inspection_form_screen.dart';
import '../final_analysis/final_analysis_screen.dart';
import 'case_progress_header.dart';
import '../final_analysis/final_analysis_screen.dart';

class CaseDetailsScreen extends StatefulWidget {
  final String caseId;

  const CaseDetailsScreen({Key? key, required this.caseId}) : super(key: key);

  @override
  State<CaseDetailsScreen> createState() => _CaseDetailsScreenState();
}

class _CaseDetailsScreenState extends State<CaseDetailsScreen> {
  CaseModel? _case;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchCaseDetails();
    });
  }

  Future<void> _fetchCaseDetails() async {
    setState(() => _isLoading = true);
    final api = Provider.of<ApiService>(context, listen: false);
    final fetchedCase = await api.getCase(widget.caseId);
    if (mounted) {
      setState(() {
        _case = fetchedCase;
        _isLoading = false;
      });
    }
  }

  void _showOverrideDialog() {
    if (_case == null || _case!.premiumDetails == null) return;

    final premiumController = TextEditingController(
      text: _case!.premiumDetails!.finalPremium.toString(),
    );
    final reasonController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Human Override"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: premiumController,
                decoration: const InputDecoration(
                  labelText: "Adjusted Premium (₹)",
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(labelText: "Override Reason"),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: "Additional Notes",
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final premium = double.tryParse(premiumController.text);
              if (premium != null && reasonController.text.isNotEmpty) {
                Navigator.pop(ctx);
                setState(() => _isLoading = true);
                final api = Provider.of<ApiService>(context, listen: false);
                await api.overrideCase(
                  widget.caseId,
                  premium,
                  reasonController.text,
                  notesController.text,
                );
                _fetchCaseDetails();
              }
            },
            child: const Text("Submit"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: CustomLoader(message: "Loading Case Details..."),
      );
    }

    if (_case == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Error")),
        body: const Center(child: Text("Case not found.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("Case #${_case!.id.substring(0, 8)}"),
        actions: [
          if (_case!.status == "Analyzed")
            IconButton(
              icon: const Icon(Icons.edit_note),
              onPressed: _showOverrideDialog,
              tooltip: "Human Override",
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CaseProgressHeader(currentStage: _case!.currentStage),
            const SizedBox(height: 24),
            _buildHeader(),
            const SizedBox(height: 24),

            if (_case!.propertyDetails != null) ...[
              _buildPropertyDetails(),
              const SizedBox(height: 24),
            ],

            if (_case!.currentStage == 1)
              Center(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PropertyFormScreen(caseId: _case!.id),
                      ),
                    ).then((_) => _fetchCaseDetails());
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text("Proceed to Stage 2: Property Details"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            if (_case!.riskAssessment != null) ...[
              _buildRiskAnalysis(
                _case!.riskAssessment!,
                "Initial Risk Analysis (Stage 2)",
              ),
              const SizedBox(height: 24),
              _buildPremiumDetails(
                _case!.premiumDetails!,
                "Initial Premium Breakdown",
              ),

              if (_case!.currentStage == 2)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                HistoryFormScreen(caseId: _case!.id),
                          ),
                        ).then((_) => _fetchCaseDetails());
                      },
                      icon: const Icon(Icons.history),
                      label: const Text("Proceed to Stage 3: Claims History"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],

            if (_case!.historyDetails != null) ...[
              const SizedBox(height: 32),
              _buildHistoryDetails(),

              if (_case!.currentStage == 3)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                InspectionFormScreen(caseId: _case!.id),
                          ),
                        ).then((_) => _fetchCaseDetails());
                      },
                      icon: const Icon(Icons.search),
                      label: const Text(
                        "Proceed to Stage 4: Inspection & Survey",
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],

            if (_case!.inspectionDetails != null) ...[
              const SizedBox(height: 32),
              _buildInspectionDetails(),

              if (_case!.currentStage == 4)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                FinalAnalysisScreen(caseId: _case!.id),
                          ),
                        ).then((_) => _fetchCaseDetails());
                      },
                      icon: const Icon(Icons.gavel),
                      label: const Text(
                        "Proceed to Stage 5: Final Underwriting Analysis",
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],

            if (_case!.finalAnalysis != null) ...[
              const SizedBox(height: 32),
              _buildFinalVerdictPanel(),
            ],

            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Applicant Profile",
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  _case!.profileDetails?.fullName ?? "Unknown",
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.badge, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      "${_case!.profileDetails?.idType ?? 'ID'}: ${_case!.profileDetails?.idNumber ?? 'N/A'}",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.phone, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      _case!.profileDetails?.phoneNumber ?? 'N/A',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _getStatusColor().withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _case!.status.toUpperCase(),
                style: TextStyle(
                  color: _getStatusColor(),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertyDetails() {
    final prop = _case!.propertyDetails!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Property Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 32),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow(
                        Icons.home,
                        "Type",
                        prop.propertyType ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.business_center,
                        "Use",
                        prop.propertyUse ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.date_range,
                        "Year Built",
                        prop.yearBuilt?.toString() ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.square_foot,
                        "Area",
                        "${prop.squareFootage ?? 'N/A'} sq ft",
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow(
                        Icons.currency_rupee,
                        "Value",
                        prop.propertyValue?.toString() ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.shield,
                        "Sum Insured",
                        prop.sumInsured?.toString() ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.location_city,
                        "City",
                        prop.city ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.verified_user,
                        "Occupancy",
                        prop.occupancyStatus ?? "N/A",
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "Safety Features",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (prop.fireSafetyAvailable) _buildBadge("Fire Safety"),
                if (prop.smokeDetectors) _buildBadge("Smoke Detectors"),
                if (prop.cctvAvailable) _buildBadge("CCTV"),
                if (prop.securityGuard) _buildBadge("Security Guard"),
                if (prop.sprinklerSystem) _buildBadge("Sprinklers"),
                if (!prop.fireSafetyAvailable &&
                    !prop.smokeDetectors &&
                    !prop.cctvAvailable &&
                    !prop.securityGuard &&
                    !prop.sprinklerSystem)
                  const Text(
                    "None reported",
                    style: TextStyle(
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text("$label: ", style: const TextStyle(color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildBadge(String text, {bool isDanger = false}) {
    Color bColor = isDanger ? Colors.red : Colors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bColor.withOpacity(0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: bColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildHistoryDetails() {
    final hist = _case!.historyDetails!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Claims History (Stage 3)",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: _buildInfoRow(
                    Icons.history,
                    "Has Claims?",
                    hist.hasPreviousClaims ? "Yes" : "No",
                  ),
                ),
                Expanded(
                  child: _buildInfoRow(
                    Icons.format_list_numbered,
                    "Total Claims",
                    hist.totalClaims.toString(),
                  ),
                ),
                Expanded(
                  child: _buildInfoRow(
                    Icons.currency_rupee,
                    "Total Amount",
                    "₹${hist.totalClaimAmount.toStringAsFixed(2)}",
                  ),
                ),
              ],
            ),
            if (hist.claims.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                "Individual Claims",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...hist.claims.map(
                (claim) => Card(
                  color: Colors.grey.withOpacity(0.1),
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Claim #${claim.claimNumber} (${claim.claimDate ?? 'N/A'})",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "₹${claim.claimAmount?.toStringAsFixed(2) ?? '0.00'}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orangeAccent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Reason: ${claim.claimReason ?? 'N/A'}",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        if (claim.claimDescription != null &&
                            claim.claimDescription!.isNotEmpty)
                          Text(
                            "Desc: ${claim.claimDescription}",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInspectionDetails() {
    final ins = _case!.inspectionDetails!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Inspection & Survey (Stage 4)",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 32),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow(
                        Icons.calendar_today,
                        "Date",
                        ins.inspectionDate ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.person,
                        "Inspector",
                        ins.inspectorName ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.check_circle_outline,
                        "Condition",
                        ins.overallPropertyCondition ?? "N/A",
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow(
                        Icons.assignment,
                        "Type",
                        ins.inspectionType ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.info_outline,
                        "Status",
                        ins.inspectionStatus ?? "N/A",
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        Icons.electrical_services,
                        "Electrical",
                        ins.electricalCondition ?? "N/A",
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "Risk Indicators Found",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (ins.fireHazardDetected)
                  _buildBadge("Fire Hazard", isDanger: true),
                if (ins.waterLeakageDetected)
                  _buildBadge("Water Leakage", isDanger: true),
                if (ins.illegalModifications)
                  _buildBadge("Illegal Mods", isDanger: true),
                if (ins.structuralDamageDetected)
                  _buildBadge("Structural Damage", isDanger: true),
                if (ins.highRiskMaterialDetected)
                  _buildBadge("High Risk Material", isDanger: true),
                if (!ins.fireHazardDetected &&
                    !ins.waterLeakageDetected &&
                    !ins.illegalModifications &&
                    !ins.structuralDamageDetected &&
                    !ins.highRiskMaterialDetected)
                  const Text(
                    "None detected",
                    style: TextStyle(
                      color: Colors.green,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "Observations",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              ins.riskObservations ?? "No additional observations.",
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskAnalysis(
    RiskAssessment risk,
    String title, {
    RiskAssessment? comparisonAssessment,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        "Risk Score",
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "${risk.riskScore}/100",
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (comparisonAssessment != null) ...[
                            const SizedBox(width: 8),
                            if (risk.riskScore > comparisonAssessment.riskScore)
                              Text(
                                "(+${risk.riskScore - comparisonAssessment.riskScore})",
                                style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            if (risk.riskScore < comparisonAssessment.riskScore)
                              Text(
                                "(${risk.riskScore - comparisonAssessment.riskScore})",
                                style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            if (risk.riskScore ==
                                comparisonAssessment.riskScore)
                              const Text(
                                "(No Change)",
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        "Risk Category",
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        risk.riskCategory,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              "Key Risk Drivers",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...risk.keyRiskDrivers.map(
              (driver) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(driver.factor),
                    _buildImpactBadge(driver.impact),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumComparisonTable(
    PremiumDetails initial,
    PremiumDetails finalPremium,
  ) {
    final override = _case!.overrideDetails;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Premium Impact Analysis",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (_case!.status == "Final Analyzed" ||
                    _case!.status == "Overridden")
                  ElevatedButton.icon(
                    onPressed: _showOverrideDialog,
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text("Edit Final Premium"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple.withOpacity(0.2),
                      foregroundColor: Colors.purple.shade200,
                    ),
                  ),
              ],
            ),
            const Divider(height: 32),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Before Claims History",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildPremiumRow("Base Premium", initial.basePremium),
                      _buildPremiumRow(
                        "Risk Adjustments",
                        initial.riskAdjustments,
                        isAdd: true,
                      ),
                      _buildPremiumRow(
                        "Discounts",
                        initial.discounts,
                        isSub: true,
                      ),
                      const Divider(),
                      _buildPremiumRow(
                        "Total Premium",
                        initial.finalPremium,
                        isBold: true,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 160,
                  color: Colors.grey.withOpacity(0.3),
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "After Claims History",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildPremiumRow(
                        "Base Premium",
                        finalPremium.basePremium,
                      ),
                      _buildPremiumRow(
                        "Risk Adjustments",
                        finalPremium.riskAdjustments,
                        isAdd: true,
                      ),
                      _buildPremiumRow(
                        "Discounts",
                        finalPremium.discounts,
                        isSub: true,
                      ),
                      const Divider(),
                      _buildPremiumRow(
                        "Final AI Premium",
                        finalPremium.finalPremium,
                        isBold: true,
                        comparisonValue: initial.finalPremium,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (override != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Human Override Premium",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.purple,
                          ),
                        ),
                        Text(
                          "₹${override.humanAdjustedPremium.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.purple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Reason: ${override.overrideReason}",
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                    if (override.notes != null && override.notes!.isNotEmpty)
                      Text(
                        "Notes: ${override.notes}",
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumDetails(
    PremiumDetails premium,
    String title, {
    bool isFinal = false,
  }) {
    final override = isFinal ? _case!.overrideDetails : null;
    final comparisonPremium = isFinal
        ? _case!.premiumDetails?.finalPremium
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 32),
            _buildPremiumRow("Base Premium", premium.basePremium),
            _buildPremiumRow(
              "Risk Adjustments",
              premium.riskAdjustments,
              isAdd: true,
            ),
            _buildPremiumRow("Discounts", premium.discounts, isSub: true),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: _buildPremiumRow(
                    isFinal ? "Final AI Premium" : "AI Final Premium",
                    premium.finalPremium,
                    isBold: true,
                    comparisonValue: comparisonPremium,
                  ),
                ),
                if (isFinal &&
                    (_case!.status == "Final Analyzed" ||
                        _case!.status == "Overridden"))
                  ElevatedButton.icon(
                    onPressed: _showOverrideDialog,
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text("Edit Premium"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple.withOpacity(0.2),
                      foregroundColor: Colors.purple.shade200,
                    ),
                  ),
              ],
            ),

            if (override != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Human Override Premium",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.purple,
                          ),
                        ),
                        Text(
                          "₹${override.humanAdjustedPremium.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.purple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Reason: ${override.overrideReason}",
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                    if (override.notes != null && override.notes!.isNotEmpty)
                      Text(
                        "Notes: ${override.notes}",
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumRow(
    String label,
    double value, {
    bool isAdd = false,
    bool isSub = false,
    bool isBold = false,
    double? comparisonValue,
  }) {
    String prefix = "";
    if (isAdd) prefix = "+ ";
    if (isSub) prefix = "- ";

    Color valColor = Colors.grey.shade300; // Better for Dark theme
    if (isAdd) valColor = Colors.redAccent;
    if (isSub) valColor = Colors.greenAccent;
    if (isBold) valColor = Colors.white;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 16 : 14,
            ),
          ),
          Row(
            children: [
              Text(
                "$prefix₹${value.toStringAsFixed(2)}",
                style: TextStyle(
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                  fontSize: isBold ? 18 : 14,
                  color: valColor,
                ),
              ),
              if (comparisonValue != null) ...[
                const SizedBox(width: 8),
                if (value > comparisonValue)
                  Text(
                    "(+₹${(value - comparisonValue).toStringAsFixed(2)})",
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                if (value < comparisonValue)
                  Text(
                    "(-₹${(comparisonValue - value).toStringAsFixed(2)})",
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                if (value == comparisonValue)
                  const Text(
                    "(No Change)",
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImpactBadge(String impact) {
    Color color = Colors.grey;
    if (impact == "High") color = Colors.red;
    if (impact == "Medium") color = Colors.orange;
    if (impact == "Low") color = Colors.green;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        impact,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Color _getStatusColor() {
    if (_case!.status.contains("Overridden")) return Colors.purple;
    if (_case!.status.contains("Analyzed")) return Colors.blue;
    return Colors.orange;
  }

  Widget _buildFinalVerdictPanel() {
    final fa = _case!.finalAnalysis!;
    
    Color verdictColor = Colors.grey;
    if (fa.finalVerdict == "Approved" || fa.finalVerdict == "Approved With Conditions") verdictColor = Colors.green;
    if (fa.finalVerdict == "Rejected") verdictColor = Colors.red;
    if (fa.finalVerdict == "Manual Review Required" || fa.finalVerdict == "Pending Review") verdictColor = Colors.orange;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Final Underwriting Verdict (Stage 5)",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        "Final Risk Score",
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "${fa.finalRiskScore ?? 'N/A'}/100",
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        "Final Decision",
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: verdictColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: verdictColor),
                        ),
                        child: Text(
                          fa.finalVerdict ?? "Pending",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: verdictColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildInfoRow(
                    Icons.thumb_up_alt_outlined,
                    "Approval Prob.",
                    "${fa.approvalProbability ?? 0}%",
                  ),
                ),
                Expanded(
                  child: _buildInfoRow(
                    Icons.warning_amber_outlined,
                    "Fraud Prob.",
                    "${fa.fraudProbability ?? 0}%",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              "Final Premium Details",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildPremiumRow("Base Premium", fa.basePremium ?? 0),
            _buildPremiumRow("After Claims Adj.", fa.claimsAdjustedPremium ?? 0),
            _buildPremiumRow("After Inspection Adj.", fa.inspectionAdjustedPremium ?? 0),
            const Divider(),
            _buildPremiumRow("Final Premium", fa.finalPremium ?? 0, isBold: true),
            
            if (fa.underwriterNotes != null && fa.underwriterNotes!.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text(
                "Underwriter Notes",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(fa.underwriterNotes!),
              ),
            ],
            
            if (fa.generatedReportPath != null) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  const Text("Final Report Available", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                ],
              ),
            ],
            
            if (fa.closedAt != null) ...[
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    "Closed by ${fa.closedBy ?? 'System'} on ${fa.closedAt}",
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ]
          ],
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import '../../models/case_model.dart';
import '../decision/decision_screen.dart';

class ResultScreen extends StatelessWidget {
  final CaseModel caseModel;

  const ResultScreen({Key? key, required this.caseModel}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final analysis = caseModel.analysis!;
    
    Color riskColor;
    if (analysis.riskLevel == "Low") riskColor = Colors.green;
    else if (analysis.riskLevel == "Medium") riskColor = Colors.orange;
    else riskColor = Colors.red;

    return Scaffold(
      appBar: AppBar(title: const Text('Risk Analysis Result')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Risk Gauge Simulation
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: riskColor.withOpacity(0.3), width: 2),
              ),
              child: Column(
                children: [
                  Text("Risk Score", style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        height: 120,
                        width: 120,
                        child: CircularProgressIndicator(
                          value: analysis.riskScore / 100,
                          strokeWidth: 12,
                          color: riskColor,
                          backgroundColor: Colors.grey.shade800,
                        ),
                      ),
                      Text(
                        "${analysis.riskScore}",
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: riskColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    analysis.riskLevel.toUpperCase(),
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: riskColor, letterSpacing: 2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Premium Recommendation
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.currency_rupee, color: Colors.amber),
                        ),
                        const SizedBox(width: 12),
                        const Text("Suggested Premium Range", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "₹${analysis.premiumRangeMin.toStringAsFixed(0)} - ₹${analysis.premiumRangeMax.toStringAsFixed(0)}",
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.amber),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Explainability (RAG Output)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.psychology, color: Colors.blueAccent),
                        SizedBox(width: 8),
                        Text("AI Insights & Key Factors", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...analysis.keyFactors.map((factor) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("• ", style: TextStyle(fontSize: 18)),
                          Expanded(child: Text(factor, style: const TextStyle(fontSize: 16))),
                        ],
                      ),
                    )).toList(),
                    const Divider(height: 32),
                    Text(
                      "Recommendation: ${analysis.recommendation}",
                      style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.lightBlue),
                    )
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: caseModel.status.contains("Decision") ? null : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DecisionScreen(caseId: caseModel.id)),
                );
              },
              child: Text(
                caseModel.status.contains("Decision") ? 'Decision Already Made' : 'Proceed to Final Decision',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

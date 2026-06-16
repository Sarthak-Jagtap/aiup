import 'package:flutter/material.dart';

class CaseProgressHeader extends StatelessWidget {
  final int currentStage;
  
  const CaseProgressHeader({Key? key, required this.currentStage}) : super(key: key);

  final List<String> stages = const [
    "Profile",
    "Property",
    "History",
    "Inspection",
    "Analysis"
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2C),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ]
      ),
      child: Column(
        children: [
          Row(
            children: List.generate(stages.length * 2 - 1, (index) {
              if (index % 2 == 0) {
                // Circle
                int stageIndex = index ~/ 2 + 1;
                bool isCompleted = stageIndex < currentStage;
                bool isCurrent = stageIndex == currentStage;
                
                return _buildStageCircle(context, stageIndex, isCompleted, isCurrent);
              } else {
                // Line
                int stageIndex = index ~/ 2 + 1;
                bool isCompleted = stageIndex < currentStage;
                return Expanded(
                  child: Container(
                    height: 4,
                    color: isCompleted ? Theme.of(context).colorScheme.primary : Colors.grey.shade800,
                  ),
                );
              }
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: stages.map((s) => Text(
              s,
              style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 12,
                fontWeight: FontWeight.bold
              ),
            )).toList(),
          )
        ],
      ),
    );
  }

  Widget _buildStageCircle(BuildContext context, int index, bool isCompleted, bool isCurrent) {
    Color color;
    if (isCompleted) {
      color = Theme.of(context).colorScheme.primary;
    } else if (isCurrent) {
      color = Theme.of(context).colorScheme.secondary;
    } else {
      color = Colors.grey.shade800;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: isCurrent ? Border.all(color: Colors.white, width: 2) : null,
      ),
      child: Center(
        child: isCompleted 
          ? const Icon(Icons.check, color: Colors.white, size: 20)
          : Text(
              "${index * 20}%", 
              style: const TextStyle(
                color: Colors.white, 
                fontSize: 12, 
                fontWeight: FontWeight.bold
              )
            ),
      ),
    );
  }
}

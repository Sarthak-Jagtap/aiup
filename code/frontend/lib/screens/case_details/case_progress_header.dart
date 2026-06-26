import 'package:flutter/material.dart';

class CaseProgressHeader extends StatelessWidget {
  final int currentStage;
  final int activeStage;
  final ValueChanged<int> onStageSelected;
  
  const CaseProgressHeader({
    Key? key,
    required this.currentStage,
    required this.activeStage,
    required this.onStageSelected,
  }) : super(key: key);

  final List<String> stages = const [
    "Profile",
    "Property",
    "History",
    "Inspection",
    "Analysis"
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F0F10) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
          width: 1.5,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                )
              ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final circleSize = 48.0;
          final trackLeftRight = circleSize / 2;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Continuous track line behind the circles
              Positioned(
                left: trackLeftRight,
                right: trackLeftRight,
                top: circleSize / 2 - 2, // Centered vertically relative to circle height
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Stack(
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: (currentStage - 1) / 4.0),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeInOutCubic,
                        builder: (context, val, child) {
                          return FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: val,
                            child: Container(
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white : Colors.black,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Interactive circles and text labels
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(stages.length, (idx) {
                  final stageIndex = idx + 1;
                  final isCompleted = stageIndex < currentStage;
                  final isActive = stageIndex == activeStage;

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => onStageSelected(stageIndex),
                          child: _buildStageCircle(context, stageIndex, isCompleted, isActive),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStageLabel(context, idx, isActive, isCompleted),
                    ],
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStageCircle(BuildContext context, int index, bool isCompleted, bool isActive) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color backgroundColor;
    Color borderColor;
    Color textColor;

    if (isActive) {
      backgroundColor = isDark ? Colors.white : Colors.black;
      borderColor = isDark ? Colors.white : Colors.black;
      textColor = isDark ? Colors.black : Colors.white;
    } else if (isCompleted) {
      backgroundColor = isDark ? const Color(0xFF18181B) : Colors.white;
      borderColor = isDark ? Colors.white70 : const Color(0xFF18181B);
      textColor = isDark ? Colors.white : Colors.black;
    } else {
      backgroundColor = isDark ? const Color(0xFF0F0F10) : const Color(0xFFF4F4F5);
      borderColor = isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7);
      textColor = isDark ? Colors.white38 : Colors.black38;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor,
        border: Border.all(
          color: borderColor,
          width: isActive ? 2.5 : 1.5,
        ),
        boxShadow: isActive && !isDark
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ]
            : [],
      ),
      child: Center(
        child: isCompleted && !isActive
            ? Icon(
                Icons.check,
                color: isDark ? Colors.white : Colors.black,
                size: 18,
              )
            : Text(
                "${index * 20}%",
                style: TextStyle(
                  color: textColor,
                  fontSize: isActive ? 12 : 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
      ),
    );
  }

  Widget _buildStageLabel(BuildContext context, int idx, bool isActive, bool isCompleted) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = stages[idx];

    Color labelColor;
    if (isActive) {
      labelColor = isDark ? Colors.white : Colors.black;
    } else if (isCompleted) {
      labelColor = isDark ? Colors.white60 : Colors.black54;
    } else {
      labelColor = isDark ? Colors.white30 : Colors.black38;
    }

    return Text(
      s,
      style: TextStyle(
        color: labelColor,
        fontSize: isActive ? 12 : 11,
        fontWeight: isActive ? FontWeight.w900 : FontWeight.bold,
        letterSpacing: 0.5,
      ),
    );
  }
}

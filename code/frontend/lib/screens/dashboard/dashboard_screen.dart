import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/theme_service.dart';
import '../../models/case_model.dart';
import '../../widgets/custom_loader.dart';
import '../../widgets/tech_grid_background.dart';
import '../case_form/case_form_screen.dart';
import '../case_details/case_details_screen.dart';
import 'dart:math' as math;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  String _searchQuery = "";
  String _statusFilter = "All";
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ApiService>(context, listen: false).fetchCases().then((_) {
        _animationController.forward();
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _navigateToDetails(String caseId) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => CaseDetailsScreen(caseId: caseId),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 0.05);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 800;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 48,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20.0),
          child: Icon(
            Icons.trending_up,
            size: 22,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        title: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            "AIUP",
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              letterSpacing: 1.0,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              themeService.isDarkMode ? Icons.brightness_2_outlined : Icons.wb_sunny_outlined,
              size: 20,
            ),
            onPressed: () => themeService.toggleTheme(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: () {
              _animationController.reset();
              Provider.of<ApiService>(context, listen: false).fetchCases().then((_) {
                _animationController.forward();
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: TechGridBackground(
        child: Consumer<ApiService>(
          builder: (context, api, child) {
            if (api.isLoading) {
              return const CustomLoader(message: "Retrieving underwriting queue...");
            }

            // 1. Calculate stats dynamically from data
            final activeCases = api.cases.length;
            final pendingReview = api.cases
                .where((c) => c.status.toLowerCase().contains("pending"))
                .length;

            double totalRiskScore = 0;
            int casesWithRisk = 0;
            for (var c in api.cases) {
              if (c.riskAssessment != null && c.riskAssessment!.riskScore > 0) {
                totalRiskScore += c.riskAssessment!.riskScore;
                casesWithRisk++;
              } else if (c.finalAnalysis != null && c.finalAnalysis!.finalRiskScore != null) {
                totalRiskScore += c.finalAnalysis!.finalRiskScore!;
                casesWithRisk++;
              }
            }
            final double averageRiskIndex = casesWithRisk > 0 ? totalRiskScore / casesWithRisk : 12.0;

            // 2. Filter cases locally by query & status
            final filteredCases = api.cases.where((c) {
              final name = (c.profileDetails?.fullName ?? "Unknown Applicant").toLowerCase();
              final location = (c.location ?? "No location").toLowerCase();
              final matchesSearch = name.contains(_searchQuery.toLowerCase()) ||
                  location.contains(_searchQuery.toLowerCase());

              final matchesStatus = _statusFilter == "All" ||
                  c.status.toLowerCase() == _statusFilter.toLowerCase() ||
                  c.status.toLowerCase().contains(_statusFilter.toLowerCase());

              return matchesSearch && matchesStatus;
            }).toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Back Button out of App Bar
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
                                  "BACK",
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
                      // --- A. TOP METRICS ROW ---
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF121212) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
                            width: 1.2,
                          ),
                          boxShadow: isDark
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                        ),
                        child: isMobile
                            ? Column(
                                children: [
                                  _buildMetricCol("Active Cases", "$activeCases"),
                                  Divider(height: 24, color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                                  _buildMetricCol("Pending Review", "$pendingReview"),
                                  Divider(height: 24, color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                                  _buildMetricCol("Risk Index Average", "${averageRiskIndex.toStringAsFixed(1)}%"),
                                ],
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  Expanded(child: _buildMetricCol("Active Cases", "$activeCases")),
                                  Container(height: 40, width: 1.2, color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                                  Expanded(child: _buildMetricCol("Pending Review", "$pendingReview")),
                                  Container(height: 40, width: 1.2, color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                                  Expanded(child: _buildMetricCol("Risk Index Average", "${averageRiskIndex.toStringAsFixed(1)}%")),
                                ],
                              ),
                      ),

                      const SizedBox(height: 32),

                      // --- B. FILTER & SEARCH BAR ---
                      if (isMobile) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: ["All", "Pending", "Analyzed", "Closed"].map((status) {
                              final isSelected = _statusFilter == status;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: ChoiceChip(
                                  label: Text(
                                    status,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: isSelected
                                          ? (isDark ? Colors.black : Colors.white)
                                          : (isDark ? Colors.white : Colors.black),
                                    ),
                                  ),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    if (selected) {
                                      setState(() {
                                        _statusFilter = status;
                                      });
                                    }
                                  },
                                  selectedColor: isDark ? Colors.white : Colors.black,
                                  backgroundColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    side: BorderSide(
                                      color: isSelected
                                          ? (isDark ? Colors.white : Colors.black)
                                          : (isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                                      width: 1.5,
                                    ),
                                  ),
                                  showCheckmark: false,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 40,
                          child: TextField(
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              hintText: "Search by applicant or city...",
                              prefixIcon: const Icon(Icons.search, size: 16),
                              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                              filled: true,
                              fillColor: isDark ? const Color(0xFF121212) : Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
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
                                  width: 1.5,
                                ),
                              ),
                            ),
                            onChanged: (val) {
                              setState(() {
                                _searchQuery = val;
                              });
                            },
                          ),
                        ),
                      ] else ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Segmented capsules
                            Expanded(
                              flex: 7,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: ["All", "Pending", "Analyzed", "Closed"].map((status) {
                                    final isSelected = _statusFilter == status;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 8.0),
                                      child: ChoiceChip(
                                        label: Text(
                                          status,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            color: isSelected
                                                ? (isDark ? Colors.black : Colors.white)
                                                : (isDark ? Colors.white : Colors.black),
                                          ),
                                        ),
                                        selected: isSelected,
                                        onSelected: (selected) {
                                          if (selected) {
                                            setState(() {
                                              _statusFilter = status;
                                            });
                                          }
                                        },
                                        selectedColor: isDark ? Colors.white : Colors.black,
                                        backgroundColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(20),
                                          side: BorderSide(
                                            color: isSelected
                                                ? (isDark ? Colors.white : Colors.black)
                                                : (isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                                            width: 1.5,
                                          ),
                                        ),
                                        showCheckmark: false,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Search field
                            Expanded(
                              flex: 4,
                              child: SizedBox(
                                height: 40,
                                child: TextField(
                                  style: const TextStyle(fontSize: 13),
                                  decoration: InputDecoration(
                                    hintText: "Search by applicant or city...",
                                    prefixIcon: const Icon(Icons.search, size: 16),
                                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                                    filled: true,
                                    fillColor: isDark ? const Color(0xFF121212) : Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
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
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                  onChanged: (val) {
                                    setState(() {
                                      _searchQuery = val;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 32),

                      // --- C. DYNAMIC QUEUE LIST ---
                      if (filteredCases.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 60),
                            child: Column(
                              children: [
                                Icon(Icons.folder_open, size: 64, color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                                const SizedBox(height: 16),
                                Text(
                                  "No matching underwriting cases.",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            int cols = constraints.maxWidth < 768 ? 1 : 2;
                            return GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: constraints.maxWidth < 768 ? 1.75 : 2.2,
                              ),
                              itemCount: filteredCases.length,
                              itemBuilder: (context, index) {
                                final c = filteredCases[index];
                                return AnimatedBuilder(
                                  animation: _animationController,
                                  builder: (context, child) {
                                    final progress = _animationController.value;
                                    final begin = (index * 0.08).clamp(0.0, 0.5);
                                    final end = (begin + 0.5).clamp(0.0, 1.0);

                                    double animationValue;
                                    if (progress <= begin) {
                                      animationValue = 0.0;
                                    } else if (progress >= end) {
                                      animationValue = 1.0;
                                    } else {
                                      final t = (progress - begin) / (end - begin);
                                      final x = 1.0 - t;
                                      animationValue = 1.0 - (x * x * x); // easeOutCubic
                                    }

                                    return Opacity(
                                      opacity: animationValue,
                                      child: Transform.translate(
                                        offset: Offset(0, (1 - animationValue) * 20),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: _buildCaseCard(c, context),
                                );
                              },
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CaseFormScreen()),
          ).then((_) {
            _animationController.reset();
            Provider.of<ApiService>(context, listen: false).fetchCases().then((_) {
              _animationController.forward();
            });
          });
        },
        backgroundColor: isDark ? Colors.white : Colors.black,
        foregroundColor: isDark ? Colors.black : Colors.white,
        icon: const Icon(Icons.add),
        label: const Text("NEW CASE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildMetricCol(String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
          ),
        ),
      ],
    );
  }

  Widget _buildCaseCard(CaseModel caseModel, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color statusColor;
    if (caseModel.status.toLowerCase().contains("closed")) {
      statusColor = isDark ? Colors.white54 : Colors.black54;
    } else if (caseModel.status.toLowerCase().contains("analyzed")) {
      statusColor = isDark ? Colors.white : Colors.black;
    } else {
      statusColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A); // Pending Muted Grey
    }

    String applicantName = caseModel.profileDetails?.fullName ?? "Unknown Applicant";
    String locationText = caseModel.location ?? "No location";
    String propValue = caseModel.propertyValue != null ? "₹${caseModel.propertyValue!.toStringAsFixed(0)}" : "N/A";

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _navigateToDetails(caseModel.id),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      applicantName,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF4F4F5),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
                        width: 1.0,
                      ),
                    ),
                    child: Text(
                      caseModel.status.toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                "ID: #${caseModel.id.substring(0, 8).toUpperCase()}",
                style: TextStyle(
                  color: isDark ? const Color(0xFF71717A) : const Color(0xFFA1A1AA),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.location_on, size: 14, color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      locationText,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.home_work_outlined, size: 14, color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      "VAL: $propValue",
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "STAGE PROGRESS",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
                    ),
                  ),
                  Text(
                    "${caseModel.progressPercent}%",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              GlitterProgressBar(
                value: caseModel.progressPercent / 100,
              ),
              const SizedBox(height: 8),
              // Delete Case button in B&W theme
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: Theme.of(context).cardTheme.color,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                        ),
                        title: const Text("Delete Underwriting Case", style: TextStyle(fontWeight: FontWeight.bold)),
                        content: const Text("Are you sure you want to permanently delete this case from the queue?"),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              "CANCEL",
                              style: TextStyle(color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A), fontWeight: FontWeight.bold),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Provider.of<ApiService>(context, listen: false).deleteCase(caseModel.id);
                              Navigator.pop(ctx);
                            },
                            child: const Text("DELETE", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Text(
                      "REMOVE CASE",
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: Colors.redAccent.withOpacity(isDark ? 0.7 : 0.9),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProgressParticle {
  final double x;
  final double y;
  final double size;
  final double baseOpacity;
  final double speed;

  ProgressParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.baseOpacity,
    required this.speed,
  });
}

class GlitterProgressBar extends StatefulWidget {
  final double value;
  const GlitterProgressBar({Key? key, required this.value}) : super(key: key);

  @override
  State<GlitterProgressBar> createState() => _GlitterProgressBarState();
}

class _GlitterProgressBarState extends State<GlitterProgressBar> with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;
  late List<ProgressParticle> _particles;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // Seed particles
    final random = math.Random(42); // deterministic seed for aesthetic distribution
    _particles = List.generate(24, (index) {
      return ProgressParticle(
        x: random.nextDouble(),
        y: 0.15 + random.nextDouble() * 0.7,
        size: 1.0 + random.nextDouble() * 1.5,
        baseOpacity: 0.3 + random.nextDouble() * 0.7,
        speed: 0.4 + random.nextDouble() * 0.6,
      );
    });
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        return CustomPaint(
          size: const Size(double.infinity, 10),
          painter: GlitterProgressPainter(
            value: widget.value,
            animationValue: _shimmerController.value,
            particles: _particles,
            isDark: isDark,
          ),
        );
      },
    );
  }
}

class GlitterProgressPainter extends CustomPainter {
  final double value;
  final double animationValue;
  final List<ProgressParticle> particles;
  final bool isDark;

  GlitterProgressPainter({
    required this.value,
    required this.animationValue,
    required this.particles,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw track background
    final Paint trackPaint = Paint()
      ..color = isDark ? const Color(0xFF18181B) : const Color(0xFFF4F4F5)
      ..style = PaintingStyle.fill;

    final RRect outerRRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    canvas.drawRRect(outerRRect, trackPaint);

    // 2. Draw progress fill
    final double progressWidth = size.width * value;
    if (progressWidth > 0) {
      final Paint fillPaint = Paint()
        ..shader = LinearGradient(
          colors: isDark
              ? [const Color(0xFF3F3F46), const Color(0xFF71717A)] // Dark grey to medium grey
              : [const Color(0xFF18181B), Colors.black], // Dark charcoal to black
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(Offset.zero & Size(progressWidth, size.height))
        ..style = PaintingStyle.fill;

      final RRect fillRRect = RRect.fromRectAndRadius(
        Offset.zero & Size(progressWidth, size.height),
        Radius.circular(size.height / 2),
      );
      canvas.drawRRect(fillRRect, fillPaint);

      // 3. Draw particles inside the progress fill
      canvas.save();
      // Clip to the progress fill area
      canvas.clipRRect(fillRRect);

      for (var particle in particles) {
        // Calculate dynamic position based on speed and animationValue
        double px = (particle.x - (animationValue * particle.speed * 0.15)) % 1.0;
        if (px < 0) px += 1.0;

        final double xPos = px * progressWidth;
        final double yPos = particle.y * size.height;

        // Twinkle opacity
        final double twinkle = (math.sin(animationValue * 2 * math.pi * 3 + particle.x * 10) + 1.0) / 2.0;
        final double opacity = (particle.baseOpacity * (0.3 + 0.7 * twinkle)).clamp(0.0, 1.0);

        final Paint particlePaint = Paint()
          ..color = Colors.white.withOpacity(opacity)
          ..style = PaintingStyle.fill;

        // Draw particle dot
        canvas.drawCircle(Offset(xPos, yPos), particle.size, particlePaint);

        // Add a tiny glow to larger particles in dark mode
        if (isDark && particle.size > 1.8) {
          final Paint glowPaint = Paint()
            ..color = Colors.white.withOpacity(opacity * 0.4)
            ..style = PaintingStyle.fill
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
          canvas.drawCircle(Offset(xPos, yPos), particle.size * 2, glowPaint);
        }
      }

      // 4. Draw a glowing head at the front of the progress fill (like a comet)
      if (progressWidth > 10) {
        final Paint headPaint = Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withOpacity(0.7),
              Colors.white.withOpacity(0.0),
            ],
          ).createShader(Rect.fromCircle(center: Offset(progressWidth, size.height / 2), radius: size.height))
          ..style = PaintingStyle.fill;

        canvas.drawCircle(Offset(progressWidth, size.height / 2), size.height * 1.5, headPaint);
      }

      canvas.restore();
    }

    // 5. Draw track border/outline (Capsule style)
    final Paint borderPaint = Paint()
      ..color = isDark ? Colors.white.withOpacity(0.8) : Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawRRect(outerRRect, borderPaint);

    // Draw outer glowing border in dark mode (shimmering aura)
    if (isDark) {
      final Paint glowBorderPaint = Paint()
        ..color = Colors.white.withOpacity(0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawRRect(outerRRect, glowBorderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant GlitterProgressPainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.isDark != isDark;
  }
}

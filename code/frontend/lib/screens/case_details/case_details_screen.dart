import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/theme_service.dart';
import '../../models/case_model.dart';
import '../../widgets/custom_loader.dart';
import '../../widgets/tech_grid_background.dart';
import 'case_progress_header.dart';
import 'widgets/profile_tab.dart';
import 'widgets/property_tab.dart';
import 'widgets/history_tab.dart';
import 'widgets/inspection_tab.dart';
import 'widgets/analysis_tab.dart';

class CaseDetailsScreen extends StatefulWidget {
  final String caseId;

  const CaseDetailsScreen({Key? key, required this.caseId}) : super(key: key);

  @override
  State<CaseDetailsScreen> createState() => _CaseDetailsScreenState();
}

class _CaseDetailsScreenState extends State<CaseDetailsScreen> {
  CaseModel? _case;
  bool _isLoading = true;
  int? _activeStage;
  String _activeTab = "OUTPUT";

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
        if (_case != null) {
          if (_activeStage == null) {
            _activeStage = _case!.currentStage;
            _updateTabSelection(_activeStage!);
          } else {
            _updateTabSelection(_activeStage!);
          }
        }
      });
    }
  }

  void _updateTabSelection(int stage) {
    if (_case == null) return;
    bool hasData = false;
    switch (stage) {
      case 1:
        hasData = _case!.profileDetails != null;
        break;
      case 2:
        hasData = _case!.propertyDetails != null;
        break;
      case 3:
        hasData = _case!.historyDetails != null;
        break;
      case 4:
        hasData = _case!.inspectionDetails != null;
        break;
      case 5:
        hasData = _case!.status == "Closed" ||
            _case!.status == "Final Analyzed" ||
            (_case!.finalAnalysis != null &&
                _case!.finalAnalysis!.underwriterNotes != null);
        break;
    }
    setState(() {
      _activeStage = stage;
      _activeTab = hasData ? "OUTPUT" : "INPUT";
    });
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

    final themeService = Provider.of<ThemeService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 120,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20.0),
          child: Row(
            children: [
              Icon(
                Icons.trending_up,
                size: 22,
                color: isDark ? Colors.white : Colors.black,
              ),
              const SizedBox(width: 8),
              Text(
                "AIUP",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  letterSpacing: 1.0,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ),
        title: Text(
          "CASE #${_case!.id.substring(0, 8).toUpperCase()}",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
            letterSpacing: 1.0,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              themeService.isDarkMode ? Icons.brightness_2_outlined : Icons.wb_sunny_outlined,
              size: 20,
            ),
            onPressed: () => themeService.toggleTheme(),
          ),
        ],
      ),
      body: TechGridBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back Button out of AppBar
                  InkWell(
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
                            "BACK TO QUEUE",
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
                  const SizedBox(height: 16),
                  
                  // Pin the interactive Progress Header at the top
                  CaseProgressHeader(
                    currentStage: _case!.currentStage,
                    activeStage: _activeStage ?? _case!.currentStage,
                    onStageSelected: (stage) {
                      _updateTabSelection(stage);
                    },
                  ),
                  const SizedBox(height: 24),
                  
                  // INPUT / OUTPUT Segmented Toggle
                  _buildTabSelector(),
                  const SizedBox(height: 24),
                  
                  // Render the subpage contents for the active stage
                  _buildActiveTabArea(),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabSelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F0F10) : const Color(0xFFF4F4F5),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTabButton("INPUT"),
            const SizedBox(width: 4),
            _buildTabButton("OUTPUT"),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String tab) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isActive = _activeTab == tab;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeTab = tab;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? (isDark ? Colors.white : Colors.black)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          tab,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            color: isActive
                ? (isDark ? Colors.black : Colors.white)
                : (isDark ? Colors.white70 : Colors.black87),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTabArea() {
    if (_case == null || _activeStage == null) return const SizedBox();

    switch (_activeStage) {
      case 1:
        return ProfileTab(
          caseModel: _case!,
          activeTab: _activeTab,
          onRefresh: _fetchCaseDetails,
        );
      case 2:
        return PropertyTab(
          caseModel: _case!,
          activeTab: _activeTab,
          onRefresh: _fetchCaseDetails,
        );
      case 3:
        return HistoryTab(
          caseModel: _case!,
          activeTab: _activeTab,
          onRefresh: _fetchCaseDetails,
        );
      case 4:
        return InspectionTab(
          caseModel: _case!,
          activeTab: _activeTab,
          onRefresh: _fetchCaseDetails,
        );
      case 5:
        return AnalysisTab(
          caseModel: _case!,
          activeTab: _activeTab,
          onRefresh: _fetchCaseDetails,
        );
      default:
        return const SizedBox();
    }
  }
}

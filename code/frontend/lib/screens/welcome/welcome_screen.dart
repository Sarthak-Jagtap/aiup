import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/theme_service.dart';
import '../../widgets/tech_grid_background.dart';
import '../dashboard/dashboard_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late List<Animation<double>> _fadeAnimations;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    // Staggered animations for different visual sections
    _fadeAnimations = List.generate(5, (index) {
      final start = index * 0.15;
      final end = (start + 0.4).clamp(0.0, 1.0);
      return CurvedAnimation(
        parent: _entranceController,
        curve: Interval(start, end, curve: Curves.easeOutCubic),
      );
    });

    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _navigateToDashboard() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const DashboardScreen(),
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

  void _showSpecsDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
            width: 1.2,
          ),
        ),
        title: Row(
          children: [
            Icon(
              Icons.terminal_outlined,
              color: isDark ? Colors.white : Colors.black,
            ),
            const SizedBox(width: 12),
            const Text(
              "AIUP ENGINE SPECS",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSpecItem("Framework", "FastAPI / Uvicorn (ASGI)"),
              _buildSpecItem("OCR Core", "Tesseract Engine v5.3.0 + PyMuPDF"),
              _buildSpecItem("Predictive Engine", "Scikit-Learn Random Forest Classifier"),
              _buildSpecItem("AI Core", "Gemini 1.5 Pro Multimodal Pipeline"),
              _buildSpecItem("Latency Profile", "Sub-150ms OCR processing response"),
              _buildSpecItem("Database Connection", "Encrypted SQLite Local Core (PostgreSQL Ready)"),
              _buildSpecItem("Encryption Standard", "AES-256 GCM Rest Data Encapsulation"),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "CLOSE",
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecItem(String key, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            key.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 768;

    return Scaffold(
      body: TechGridBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Header (AIUP logo + Switcher)
                  AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimations[0].value,
                        child: Transform.translate(
                          offset: Offset(0, (1 - _fadeAnimations[0].value) * -10),
                          child: child,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.trending_up,
                                size: 28,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "AIUP",
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: isDark ? Colors.white : Colors.black,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                isDark ? "DARK MODE" : "LIGHT MODE",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                  color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: Icon(
                                  isDark ? Icons.brightness_2_outlined : Icons.wb_sunny_outlined,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                                onPressed: () => themeService.toggleTheme(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 60),

                  // 2. Hero Section
                  AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimations[1].value,
                        child: Transform.translate(
                          offset: Offset(0, (1 - _fadeAnimations[1].value) * 15),
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        Text(
                          "INSTITUTIONAL ENGINE",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3.0,
                            color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Intelligent Risk Assessment &\nAutomated Underwriting",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isMobile ? 32 : 56,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                            letterSpacing: -1.0,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Text(
                              "Leverage neural processing for high-stakes insurance decisions. Precise risk quantification at microsecond latency.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: isMobile ? 15 : 18,
                                height: 1.5,
                                color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 36),
                        // Hero Buttons Row
                        Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          alignment: WrapAlignment.center,
                          children: [
                            ElevatedButton(
                              onPressed: _navigateToDashboard,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
                              ),
                              child: const Text(
                                "GET STARTED...",
                                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
                              ),
                            ),
                            OutlinedButton(
                              onPressed: _showSpecsDialog,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
                              ),
                              child: const Text(
                                "TECHNICAL SPECS",
                                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 80),

                  // 3. 4-Column Feature Modules Grid
                  AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimations[2].value,
                        child: Transform.translate(
                          offset: Offset(0, (1 - _fadeAnimations[2].value) * 15),
                          child: child,
                        ),
                      );
                    },
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        int crossAxisCount = 4;
                        if (constraints.maxWidth < 600) {
                          crossAxisCount = 1;
                        } else if (constraints.maxWidth < 900) {
                          crossAxisCount = 2;
                        }

                        return GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: isMobile ? 1.25 : 0.68,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          children: [
                            _buildModuleCard(
                              icon: Icons.description_outlined,
                              title: "Document OCR",
                              tagline: "Automated Data Extraction",
                              description:
                                  "Advanced machine vision pipeline for high-fidelity extraction of non-standard insurance data.",
                            ),
                            _buildModuleCard(
                              icon: Icons.analytics_outlined,
                              title: "Predictive Risk",
                              tagline: "Risk Score Modeling",
                              description:
                                  "Real-time risk modeling utilizing Bayesian networks to calculate policy exposure variances.",
                            ),
                            _buildModuleCard(
                              icon: Icons.calculate_outlined,
                              title: "Premium Pricing",
                              tagline: "Dynamic Quote Generation",
                              description:
                                  "Dynamic engines that calibrate pricing based on live market volatility and historical actuarial data.",
                            ),
                            _buildModuleCard(
                              icon: Icons.api_outlined,
                              title: "API Prediction",
                              tagline: "Seamless Integration",
                              description:
                                  "Sub-second underwriting responses via secure REST endpoints for institutional integration.",
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 100),

                  // 4. Actuarial Core & Live Metrics Section
                  AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimations[3].value,
                        child: Transform.translate(
                          offset: Offset(0, (1 - _fadeAnimations[3].value) * 20),
                          child: child,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Flex(
                        direction: isMobile ? Axis.vertical : Axis.horizontal,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: isMobile ? 0 : 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Actuarial Core & Live Metrics",
                                  style: TextStyle(
                                    fontSize: isMobile ? 28 : 36,
                                    fontWeight: FontWeight.w900,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  "Optimize risk intake. AIUP provides carriers with real-time exposure analytics, dynamic actuarial tracking, and customizable predictive models to refine underwriting precision.",
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.6,
                                    color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                _buildCheckItem("Dynamic Exposure Mapping",
                                    "Granular data projection across geographical and construction hazard vectors."),
                                const SizedBox(height: 16),
                                _buildCheckItem("Dynamic Actuarial Tracking",
                                    "Real-time premium calibrations reflecting property and profile updates."),
                                const SizedBox(height: 16),
                                _buildCheckItem("Verifiable Audit Trail",
                                    "Cryptographically signed logs of model parameters and risk score metrics."),
                              ],
                            ),
                          ),
                          if (!isMobile) const SizedBox(width: 60),
                          if (isMobile) const SizedBox(height: 40),
                          Expanded(
                            flex: isMobile ? 0 : 5,
                            child: Container(
                              height: 320,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF121212) : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
                                  width: 1.2,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  // Custom painted actuarial graph
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: ActuarialChartPainter(isDark: isDark),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 16,
                                    left: 16,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.8),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        "LIVE RISK VECTOR (EXPOSURE)",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 100),

                  // 5. Enterprise Footer
                  AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimations[4].value,
                        child: child,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.only(top: 48, bottom: 24),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
                            width: 1.2,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                flex: 4,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.trending_up,
                                          size: 20,
                                          color: isDark ? Colors.white : Colors.black,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          "AIUP",
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.0,
                                            color: isDark ? Colors.white : Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      "Institutional Underwriting for the Autonomous Age. Built for precision. Engineered for scale.",
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.5,
                                        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 40),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildFooterHeader("Legal"),
                                    _buildFooterLink("Privacy Policy"),
                                    _buildFooterLink("Terms of Service"),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildFooterHeader("Support"),
                                    _buildFooterLink("API Docs"),
                                    _buildFooterLink("Contact"),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 60),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "© 2026 AIUP Institutional Underwriting. All rights reserved.",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? const Color(0xFF71717A) : const Color(0xFFA1A1AA),
                                ),
                              ),
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.white : Colors.black,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "SYSTEM STATUS: OPERATIONAL",
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModuleCard({
    required IconData icon,
    required String title,
    required String tagline,
    required String description,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 220,
              color: isDark ? Colors.white : Colors.black,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tagline,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckItem(String title, String description) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(
            Icons.check_circle_outline,
            size: 18,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooterHeader(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
          color: isDark ? Colors.white : Colors.black,
        ),
      ),
    );
  }

  Widget _buildFooterLink(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () {},
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B),
          ),
        ),
      ),
    );
  }
}

// Custom Painter to draw technical actuarial graph lines
class ActuarialChartPainter extends CustomPainter {
  final bool isDark;

  ActuarialChartPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final gridColor = isDark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.04);
    final axisColor = isDark ? Colors.white.withOpacity(0.12) : Colors.black.withOpacity(0.12);
    final lineColor = isDark ? Colors.white : Colors.black;

    final paintGrid = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    final paintAxis = Paint()
      ..color = axisColor
      ..strokeWidth = 1.5;

    final paintLine = Paint()
      ..color = lineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Draw horizontal grid lines
    double gridSpacing = size.height / 5;
    for (int i = 1; i < 5; i++) {
      double y = i * gridSpacing;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paintGrid);
    }

    // Draw vertical grid lines
    double xSpacing = size.width / 6;
    for (int i = 1; i < 6; i++) {
      double x = i * xSpacing;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paintGrid);
    }

    // Draw border
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paintAxis);

    // Actuarial data path points
    final path = Path();
    path.moveTo(0, size.height * 0.7);
    path.cubicTo(
      size.width * 0.2, size.height * 0.9,
      size.width * 0.35, size.height * 0.2,
      size.width * 0.5, size.height * 0.55,
    );
    path.cubicTo(
      size.width * 0.65, size.height * 0.9,
      size.width * 0.8, size.height * 0.1,
      size.width, size.height * 0.35,
    );

    // Draw gradient fill below the curve
    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withOpacity(0.15),
          lineColor.withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paintLine);

    // Draw dots at peak/trough points
    final dotPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.55), 4, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.1), 4, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/theme_service.dart';
import '../../widgets/tech_grid_background.dart';
import '../dashboard/dashboard_screen.dart';
import 'dart:math' as math;

class CaseCreationLoadingScreen extends StatefulWidget {
  final Future<String?> caseCreationFuture;
  const CaseCreationLoadingScreen({Key? key, required this.caseCreationFuture}) : super(key: key);

  @override
  State<CaseCreationLoadingScreen> createState() => _CaseCreationLoadingScreenState();
}

class _CaseCreationLoadingScreenState extends State<CaseCreationLoadingScreen> {
  double _progressPercent = 0.0;
  String _statusText = "Saving profile details...";
  bool _isApiDone = false;
  bool _isAnimationDone = false;
  String? _caseId;
  String? _errorMessage;
  late Timer _timer;

  @override
  void initState() {
    super.initState();

    // 1. Start the progress simulation timer
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      
      setState(() {
        if (_progressPercent < 22) {
          _progressPercent += 0.55; // Reach 22% in ~2s
          if (_progressPercent >= 22) {
            _progressPercent = 22;
            _statusText = "Uploading document attachments...";
          }
        } else if (_progressPercent < 57) {
          _progressPercent += 0.875; // Reach 57% in ~2s
          if (_progressPercent >= 57) {
            _progressPercent = 57;
            _statusText = "Creating underwriting case...";
          }
        } else if (_progressPercent < 89) {
          _progressPercent += 0.8; // Reach 89% in ~2s
          if (_progressPercent >= 89) {
            _progressPercent = 89;
            _statusText = "Finalizing case profile...";
          }
        } else if (_progressPercent < 99) {
          _progressPercent += 0.25; // Reach 99% in ~2s
          if (_progressPercent >= 99) {
            _progressPercent = 99;
          }
        } else if (_progressPercent == 99) {
          // Pause here at 99% and wait for the API call
          if (_isApiDone) {
            if (_errorMessage != null) {
              timer.cancel();
              _statusText = _errorMessage!;
            } else {
              _progressPercent = 100;
              final shortId = (_caseId != null && _caseId!.length > 8)
                  ? _caseId!.substring(0, 8).toUpperCase()
                  : _caseId;
              _statusText = shortId != null
                  ? "Done! Underwriting case successfully created. (ID: $shortId)"
                  : "Done! Underwriting case successfully created.";
              _isAnimationDone = true;
              timer.cancel();
            }
          }
        }
      });
    });

    // 2. Await the background case creation future
    widget.caseCreationFuture.then((caseId) {
      if (mounted) {
        setState(() {
          _isApiDone = true;
          if (caseId != null) {
            _caseId = caseId;
          } else {
            _errorMessage = "Failed to create case. Please verify credentials.";
          }
        });
      }
    }).catchError((err) {
      if (mounted) {
        setState(() {
          _isApiDone = true;
          _errorMessage = "Error connecting to server. Please try again.";
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 100,
        leading: Row(
          children: [
            const SizedBox(width: 16),
            Icon(
              Icons.trending_up,
              size: 22,
              color: isDark ? Colors.white : Colors.black,
            ),
            const SizedBox(width: 6),
            Text(
              "AIUP",
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: 1.0,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
        title: Text(
          "CREATING CASE",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            letterSpacing: 1.5,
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
          const SizedBox(width: 8),
        ],
      ),
      body: TechGridBackground(
        child: Center(
          child: Container(
            width: 480,
            padding: const EdgeInsets.all(40),
            margin: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F0F10) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _errorMessage != null
                    ? Colors.redAccent
                    : (isDark ? const Color(0xFF27272A) : const Color(0xFF18181B)),
                width: 1.5,
              ),
              boxShadow: isDark
                  ? []
                  : [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      )
                    ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Header icon/percentage
                if (_errorMessage != null)
                  const Icon(Icons.error_outline, size: 64, color: Colors.redAccent)
                else if (_isAnimationDone)
                  Icon(Icons.check_circle_outline, size: 64, color: isDark ? Colors.white : Colors.black)
                else
                  Text(
                    "${_progressPercent.toInt()}%",
                    style: TextStyle(
                      fontSize: 54,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : Colors.black,
                      letterSpacing: -1.0,
                    ),
                  ),
                const SizedBox(height: 24),
                // 2. Status message
                Text(
                  _statusText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _errorMessage != null
                        ? Colors.redAccent
                        : (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
                const SizedBox(height: 32),
                // 3. Simulated progress bar with sparkles
                if (_errorMessage == null)
                  SizedBox(
                    height: 10,
                    width: double.infinity,
                    child: GlitterProgressBar(value: _progressPercent / 100),
                  ),
                const SizedBox(height: 40),
                // 4. Action button (Done or Back)
                if (_isAnimationDone)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const DashboardScreen()),
                          (route) => false,
                        );
                      },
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
                      child: const Text(
                        'DONE',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                      ),
                    ),
                  )
                else if (_errorMessage != null)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: _errorMessage != null ? Colors.redAccent : (isDark ? Colors.white : Colors.black),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: _errorMessage != null ? Colors.redAccent : (isDark ? Colors.white : Colors.black),
                            width: 1.5,
                          ),
                        ),
                      ),
                      child: const Text(
                        'BACK',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Sparkle particle model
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

    final random = math.Random(42);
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
    final Paint trackPaint = Paint()
      ..color = isDark ? const Color(0xFF18181B) : const Color(0xFFF4F4F5)
      ..style = PaintingStyle.fill;

    final RRect outerRRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    canvas.drawRRect(outerRRect, trackPaint);

    final double progressWidth = size.width * value;
    if (progressWidth > 0) {
      final Paint fillPaint = Paint()
        ..shader = LinearGradient(
          colors: isDark
              ? [const Color(0xFF3F3F46), const Color(0xFF71717A)]
              : [const Color(0xFF18181B), Colors.black],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(Offset.zero & Size(progressWidth, size.height))
        ..style = PaintingStyle.fill;

      final RRect fillRRect = RRect.fromRectAndRadius(
        Offset.zero & Size(progressWidth, size.height),
        Radius.circular(size.height / 2),
      );
      canvas.drawRRect(fillRRect, fillPaint);

      canvas.save();
      canvas.clipRRect(fillRRect);

      for (var particle in particles) {
        double px = (particle.x - (animationValue * particle.speed * 0.15)) % 1.0;
        if (px < 0) px += 1.0;

        final double xPos = px * progressWidth;
        final double yPos = particle.y * size.height;

        final double twinkle = (math.sin(animationValue * 2 * math.pi * 3 + particle.x * 10) + 1.0) / 2.0;
        final double opacity = (particle.baseOpacity * (0.3 + 0.7 * twinkle)).clamp(0.0, 1.0);

        final Paint particlePaint = Paint()
          ..color = Colors.white.withOpacity(opacity)
          ..style = PaintingStyle.fill;

        canvas.drawCircle(Offset(xPos, yPos), particle.size, particlePaint);

        if (isDark && particle.size > 1.8) {
          final Paint glowPaint = Paint()
            ..color = Colors.white.withOpacity(opacity * 0.4)
            ..style = PaintingStyle.fill
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
          canvas.drawCircle(Offset(xPos, yPos), particle.size * 2, glowPaint);
        }
      }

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

    final Paint borderPaint = Paint()
      ..color = isDark ? Colors.white.withOpacity(0.8) : Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawRRect(outerRRect, borderPaint);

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

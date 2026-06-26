import 'dart:math';
import 'package:flutter/material.dart';

class TechGridBackground extends StatefulWidget {
  final Widget child;

  const TechGridBackground({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  State<TechGridBackground> createState() => _TechGridBackgroundState();
}

class _TechGridBackgroundState extends State<TechGridBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Particle> _particles = [];
  final Random _random = Random();

  // High performance: Use ValueNotifier for mouse tracking to avoid rebuilding the widget tree on every hover tick.
  final ValueNotifier<Offset?> _mousePositionNotifier = ValueNotifier<Offset?>(null);

  final int _particleCount = 80;
  final double _maxDistance = 120.0;
  final double _mouseInfluenceRadius = 150.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    // Initialize particles once
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final size = MediaQuery.of(context).size;
      for (int i = 0; i < _particleCount; i++) {
        _particles.add(
          Particle(
            position: Offset(
              _random.nextDouble() * size.width,
              _random.nextDouble() * size.height,
            ),
            velocity: Offset(
              (_random.nextDouble() - 0.5) * 0.8,
              (_random.nextDouble() - 0.5) * 0.8,
            ),
            size: _random.nextDouble() * 2.0 + 1.0,
            baseOpacity: _random.nextDouble() * 0.35 + 0.15,
          ),
        );
      }
    });

    _controller.addListener(_updateParticles);
  }

  void _updateParticles() {
    if (_particles.isEmpty) return;
    final size = MediaQuery.of(context).size;
    final mousePos = _mousePositionNotifier.value;

    for (var particle in _particles) {
      // 1. Base drifting motion
      particle.position += particle.velocity;

      // Screen boundary wrapping
      if (particle.position.dx < -20) particle.position = Offset(size.width + 20, particle.position.dy);
      if (particle.position.dx > size.width + 20) particle.position = Offset(-20, particle.position.dy);
      if (particle.position.dy < -20) particle.position = Offset(particle.position.dx, size.height + 20);
      if (particle.position.dy > size.height + 20) particle.position = Offset(particle.position.dx, -20);

      // 2. Mouse interaction (Repulsion / Attraction dynamic)
      if (mousePos != null) {
        final direction = particle.position - mousePos;
        final distance = direction.distance;

        if (distance < _mouseInfluenceRadius && distance > 0) {
          // Calculate push force: stronger when closer
          final force = (_mouseInfluenceRadius - distance) / _mouseInfluenceRadius;
          final normalDirection = Offset(direction.dx / distance, direction.dy / distance);
          
          // Smoothly displace particle away from mouse
          particle.position += normalDirection * force * 1.8;
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_updateParticles);
    _controller.dispose();
    _mousePositionNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return MouseRegion(
      // High Performance: Update the value notifier directly. 
      // Do NOT call setState() here, to prevent rebuilding the entire screen layout.
      onHover: (event) {
        _mousePositionNotifier.value = event.localPosition;
      },
      onExit: (_) {
        _mousePositionNotifier.value = null;
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF09090B),
                    Color(0xFF020205),
                  ],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFFFFF),
                    Color(0xFFF1F5F9),
                  ],
                ),
        ),
        child: Stack(
          children: [
            // Background custom paint layer
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: ConstellationPainter(
                    particles: _particles,
                    mousePositionNotifier: _mousePositionNotifier,
                    isDark: isDark,
                    maxDistance: _maxDistance,
                    repaint: Listenable.merge([_controller, _mousePositionNotifier]),
                  ),
                ),
              ),
            ),
            // Interactive content layered on top
            Positioned.fill(
              child: widget.child,
            ),
          ],
        ),
      ),
    );
  }
}

class Particle {
  Offset position;
  Offset velocity;
  double size;
  double baseOpacity;

  Particle({
    required this.position,
    required this.velocity,
    required this.size,
    required this.baseOpacity,
  });
}

class ConstellationPainter extends CustomPainter {
  final List<Particle> particles;
  final ValueNotifier<Offset?> mousePositionNotifier;
  final bool isDark;
  final double maxDistance;

  ConstellationPainter({
    required this.particles,
    required this.mousePositionNotifier,
    required this.isDark,
    required this.maxDistance,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final mousePos = mousePositionNotifier.value;

    final gridColor = isDark
        ? Colors.white.withOpacity(0.02)
        : Colors.black.withOpacity(0.02);
    final particleColor = isDark
        ? Colors.white
        : Colors.black;

    final Paint linePaint = Paint()..strokeWidth = 0.8;
    final Paint particlePaint = Paint()..style = PaintingStyle.fill;
    final Paint gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    // 1. Draw static geometric background grid
    const double gridSpacing = 60.0;
    for (double x = 0; x < size.width; x += gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (particles.isEmpty) return;

    // 2. Draw connections between nearby particles (Constellation network)
    for (int i = 0; i < particles.length; i++) {
      final p1 = particles[i];
      for (int j = i + 1; j < particles.length; j++) {
        final p2 = particles[j];
        final dist = (p1.position - p2.position).distance;

        if (dist < maxDistance) {
          // Dynamic opacity: lines fade as distance approaches maxDistance
          final alpha = (1.0 - (dist / maxDistance)) * 0.28;
          linePaint.color = particleColor.withOpacity(alpha);
          canvas.drawLine(p1.position, p2.position, linePaint);
        }
      }

      // Draw connection to the mouse cursor
      if (mousePos != null) {
        final distToMouse = (p1.position - mousePos).distance;
        if (distToMouse < maxDistance * 1.2) {
          final alpha = (1.0 - (distToMouse / (maxDistance * 1.2))) * 0.35;
          linePaint.color = particleColor.withOpacity(alpha);
          canvas.drawLine(p1.position, mousePos, linePaint);
        }
      }
    }

    // 3. Draw particles
    for (var p in particles) {
      particlePaint.color = particleColor.withOpacity(p.baseOpacity);
      canvas.drawCircle(p.position, p.size, particlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant ConstellationPainter oldDelegate) {
    return true; // Continuously animated
  }
}

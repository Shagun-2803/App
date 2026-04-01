import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/constants.dart';
import '../../providers/vehicle_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  late AnimationController _ringController;
  late AnimationController _textController;
  late AnimationController _boltController;
  late AnimationController _progressController;

  late Animation<double> _ringScale;
  late Animation<double> _ringOpacity;
  late Animation<double> _textOffset;
  late Animation<double> _textOpacity;
  late Animation<double> _boltOpacity;
  late Animation<double> _progress;

  String _statusText = 'INITIALIZING...';

  @override
  void initState() {
    super.initState();

    // Ring expand animation
    _ringController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800),
    );
    _ringScale   = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.elasticOut));
    _ringOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeIn));

    // Text rise animation
    _textController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700),
    );
    _textOffset  = Tween<double>(begin: 20.0, end: 0.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut));
    _textOpacity = Tween<double>(begin: 0.0,  end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeIn));

    // Bolt pulse
    _boltController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 300),
    );
    _boltOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(_boltController);

    // Progress bar
    _progressController = AnimationController(
      vsync: this, duration: const Duration(seconds: 2),
    );
    _progress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut));

    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 200));

    // 1. Rings expand
    _ringController.forward();
    await Future.delayed(const Duration(milliseconds: 400));

    // 2. Bolt appears
    _boltController.forward();
    await Future.delayed(const Duration(milliseconds: 300));

    // 3. Text rises
    _textController.forward();
    await Future.delayed(const Duration(milliseconds: 200));

    // 4. Start progress bar + init in parallel
    _progressController.forward();
    setState(() => _statusText = 'INITIALIZING...');

    // Run minimum delay AND vehicle init in parallel
    // App opens no matter what (offline mode if both fail)
    final vehicle = context.read<VehicleProvider>();
    await Future.wait([
      Future.delayed(
        const Duration(seconds: AppConstants.splashMinSeconds)),
      vehicle.init().then((_) {
        if (mounted) setState(() => _statusText = 'READY');
      }).catchError((_) {
        if (mounted) setState(() => _statusText = 'OFFLINE MODE');
      }),
    ]);

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  void dispose() {
    _ringController.dispose();
    _textController.dispose();
    _boltController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: Stack(
        children: [
          // Background radial glow
          Center(
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.cyan.withOpacity(0.07),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          // HUD grid
          Positioned.fill(
            child: CustomPaint(painter: _GridPainter()),
          ),

          // Corner brackets
          ..._corners(),

          // Center content
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pulsing rings + logo
                AnimatedBuilder(
                  animation: _ringController,
                  builder: (_, __) => Opacity(
                    opacity: _ringOpacity.value,
                    child: Transform.scale(
                      scale: _ringScale.value,
                      child: _buildLogo(),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                // Title text
                AnimatedBuilder(
                  animation: _textController,
                  builder: (_, __) => Opacity(
                    opacity: _textOpacity.value,
                    child: Transform.translate(
                      offset: Offset(0, _textOffset.value),
                      child: _buildTitle(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bottom: progress bar + status
          Positioned(
            bottom: 80, left: 0, right: 0,
            child: Column(
              children: [
                // Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) => _buildDot(i)),
                ),
                const SizedBox(height: 12),
                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 100),
                  child: AnimatedBuilder(
                    animation: _progress,
                    builder: (_, __) => ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: _progress.value,
                        backgroundColor: Colors.white.withOpacity(0.06),
                        valueColor: AlwaysStoppedAnimation(AppColors.cyan),
                        minHeight: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _statusText,
                  style: GoogleFonts.orbitron(
                    fontSize: 10,
                    color: AppColors.darkDim,
                    letterSpacing: 0.15,
                  ),
                ),
              ],
            ),
          ),

          // Team badge at very bottom
          Positioned(
            bottom: 44, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.darkBorder),
                  borderRadius: BorderRadius.circular(100),
                  color: AppColors.cyan.withOpacity(0.04),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6, height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.green,
                        boxShadow: [BoxShadow(
                          color: AppColors.green.withOpacity(0.5),
                          blurRadius: 6,
                        )],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'TEAM VALORIAN · PCCOE',
                      style: GoogleFonts.orbitron(
                        fontSize: 9,
                        color: AppColors.darkDim,
                        letterSpacing: 0.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return SizedBox(
      width: 160, height: 160,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer rotating ring
          _RotatingRing(size: 160, color: AppColors.cyan.withOpacity(0.3)),
          // Inner counter-rotating ring
          _RotatingRing(size: 124, color: AppColors.green.withOpacity(0.25),
              reverse: true, duration: const Duration(seconds: 2)),
          // Core
          Container(
            width: 88, height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.cyan.withOpacity(0.2),
                AppColors.cyan.withOpacity(0.04),
              ]),
              border: Border.all(color: AppColors.cyan.withOpacity(0.3)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cyan.withOpacity(0.15),
                  blurRadius: 30, spreadRadius: 5,
                ),
              ],
            ),
            child: AnimatedBuilder(
              animation: _boltOpacity,
              builder: (_, __) => Opacity(
                opacity: _boltOpacity.value,
                child: const Center(
                  child: Text('⚡', style: TextStyle(fontSize: 36)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return Column(
      children: [
        Text(
          'SMART ELECTRIC VEHICLE',
          style: GoogleFonts.orbitron(
            fontSize: 10,
            color: AppColors.cyan.withOpacity(0.7),
            letterSpacing: 0.35,
          ),
        ),
        const SizedBox(height: 6),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Colors.white, AppColors.cyan],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(bounds),
          child: Text(
            'VALORIAN',
            style: GoogleFonts.orbitron(
              fontSize: 32, fontWeight: FontWeight.w900,
              color: Colors.white, letterSpacing: 0.08,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'POWERED BY TEAM VALORIAN',
          style: GoogleFonts.rajdhani(
            fontSize: 12, fontWeight: FontWeight.w300,
            color: AppColors.darkDim, letterSpacing: 0.18,
          ),
        ),
      ],
    );
  }

  Widget _buildDot(int index) {
    return Container(
      width: 5, height: 5,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.cyan.withOpacity(0.4),
      ),
    );
  }

  List<Widget> _corners() {
    return [
      Positioned(top: 52, left: 24,  child: _Corner()),
      Positioned(top: 52, right: 24, child: _Corner(flipX: true)),
      Positioned(bottom: 36, left: 24,  child: _Corner(flipY: true)),
      Positioned(bottom: 36, right: 24, child: _Corner(flipX: true, flipY: true)),
    ];
  }
}

// ── Supporting widgets ──────────────────────────

class _RotatingRing extends StatefulWidget {
  final double size;
  final Color  color;
  final bool   reverse;
  final Duration duration;

  const _RotatingRing({
    required this.size,
    required this.color,
    this.reverse  = false,
    this.duration = const Duration(seconds: 3),
  });

  @override
  State<_RotatingRing> createState() => _RotatingRingState();
}

class _RotatingRingState extends State<_RotatingRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: widget.reverse
          ? Tween(begin: 1.0, end: 0.0).animate(_c)
          : _c,
      child: Container(
        width: widget.size, height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: widget.color, width: 1),
        ),
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  final bool flipX, flipY;
  const _Corner({this.flipX = false, this.flipY = false});

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scaleX: flipX ? -1 : 1,
      scaleY: flipY ? -1 : 1,
      child: SizedBox(
        width: 28, height: 28,
        child: CustomPaint(painter: _CornerPainter()),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.cyan.withOpacity(0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.cyan.withOpacity(0.025)
      ..strokeWidth = 0.5;
    const spacing = 40.0;
    for (double x = 0; x < size.width;  x += spacing)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    for (double y = 0; y < size.height; y += spacing)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

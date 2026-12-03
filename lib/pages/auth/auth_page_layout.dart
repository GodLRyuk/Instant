import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AuthPageLayout extends StatelessWidget {
  const AuthPageLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  static const brandGreen = Color(0xFF53D288);
  static const surface = Color(0xFFF7F9FA);
  static const ink = Color(0xFF181818);

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AuthPageLayout.surface,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              ColoredBox(
                color: const Color(0xFF102417),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF88C641),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
                  ),
                  padding: const EdgeInsets.only(top: 4),
                  child: Material(
                    color: AuthPageLayout.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: child,
                        ),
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

  Widget _buildHeader() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF206743), Color(0xFF304B1D), Color(0xFF102417)],
        ),
      ),
      child: CustomPaint(
        painter: _AuthGrid(),
        child: SafeArea(
          bottom: false,
          minimum: const EdgeInsets.symmetric(horizontal: 20),
          child: Padding(
            padding: const EdgeInsets.only(top: 25, bottom: 29),
            child: Column(
              children: [
                Image.asset(
                  'assets/images/logo_transperent.png',
                  width: 210,
                  height: 94,
                  fit: BoxFit.contain,
                  semanticLabel: 'Instant Delivery',
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthGrid extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final horizon = size.height * .53;
    final depth = size.height - horizon;
    final center = size.width / 2;
    final paint = Paint()
      ..color = const Color(0x3A88C641)
      ..strokeWidth = 1;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var line = -9; line <= 9; line++) {
      canvas.drawLine(
        Offset(center + line * size.width * .018, horizon),
        Offset(center + line * size.width * .125, size.height),
        paint,
      );
    }
    for (var line = 1; line <= 9; line++) {
      final fraction = line / 9;
      final y = horizon + depth * fraction * fraction;
      final halfWidth = size.width * (.16 + fraction * .55);
      canvas.drawLine(
        Offset(center - halfWidth, y),
        Offset(center + halfWidth, y),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AuthGrid oldDelegate) => false;
}

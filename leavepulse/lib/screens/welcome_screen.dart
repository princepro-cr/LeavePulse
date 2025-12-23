import 'dart:math';
import 'package:flutter/material.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isLastPage = false;
  bool _isAnimating = false;

  late AnimationController _bgController;
  late AnimationController _transitionController;
  late AnimationController _floatController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _transitionController, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _bgController.dispose();
    _transitionController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: "Welcome to LeavePulse",
      description:
          "Experience a modern approach to leave management. Smart, efficient, and designed for your workflow.",
      icon: Icons.workspace_premium_rounded,
      gradientColors: [Color(0xFF667eea), Color(0xFF764ba2)],
      accentColor: Color(0xFF9333ea),
    ),
    OnboardingPage(
      title: "Instant Requests",
      description:
          "Submit and track leave requests in seconds. Real-time updates keep everyone in sync.",
      icon: Icons.bolt_rounded,
      gradientColors: [Color(0xFF11998e), Color(0xFF38ef7d)],
      accentColor: Color(0xFF059669),
    ),
    OnboardingPage(
      title: "Complete Visibility",
      description:
          "Track your balance, view team calendars, and manage approvals from one unified dashboard.",
      icon: Icons.dashboard_customize_rounded,
      gradientColors: [Color(0xFFfa709a), Color(0xFFfee140)],
      accentColor: Color(0xFFf59e0b),
    ),
  ];

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
      _isLastPage = index == _pages.length - 1;
    });
  }

  void _nextPage() {
    if (_isLastPage) {
      _navigateToLogin();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _navigateToLogin() async {
    if (_isAnimating) return;
    setState(() => _isAnimating = true);

    await _transitionController.forward();
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentColors = _pages[_currentPage].gradientColors;

    return Scaffold(
      body: Stack(
        children: [
          // Enhanced animated gradient background
          AnimatedBuilder(
            animation: _bgController,
            builder: (context, _) {
              final t = (_bgController.value * 0.5) + 0.25;
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(currentColors[0], currentColors[1], t)!,
                      Color.lerp(currentColors[1], currentColors[0], 1 - t)!,
                    ],
                  ),
                ),
              );
            },
          ),

          // Mesh gradient overlay
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: MeshGradientPainter(_bgController, currentColors),
              ),
            ),
          ),

          // Onboarding content
          SafeArea(
            child: Column(
              children: [
                // Top bar with skip
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Logo or app name
                      Text(
                        "LeavePulse",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                      // Skip button
                      TextButton(
                        onPressed: _navigateToLogin,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withOpacity(0.15),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          "Skip",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // PageView
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pages.length,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, index) =>
                        _buildPage(_pages[index], index == _currentPage),
                  ),
                ),

                // Indicators & Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                  child: Column(
                    children: [
                      // Page indicators
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _pages.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 5.0),
                            height: 8,
                            width: _currentPage == i ? 32 : 8,
                            decoration: BoxDecoration(
                              color: _currentPage == i
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.35),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 48),

                      // Next / Get Started button
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _nextPage,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 60),
                            backgroundColor: Colors.white,
                            foregroundColor: _pages[_currentPage].accentColor,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: Row(
                              key: ValueKey(_isLastPage),
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _isLastPage ? "Get Started" : "Continue",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  _isLastPage
                                      ? Icons.arrow_forward_rounded
                                      : Icons.arrow_forward_rounded,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Fade transition overlay
          if (_isAnimating)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _transitionController,
                builder: (context, _) {
                  return Container(
                    color: Colors.white.withOpacity(_fadeAnimation.value),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPage(OnboardingPage page, bool isActive) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 500),
      opacity: isActive ? 1.0 : 0.4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated icon container
            AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, sin(_floatController.value * pi * 2) * 10),
                  child: AnimatedScale(
                    scale: isActive ? 1 : 0.8,
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Container(
                        margin: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withOpacity(0.3),
                              Colors.white.withOpacity(0.1),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Icon(
                          page.icon,
                          size: 70,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 60),

            // Title
            Text(
              page.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                height: 1.2,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 24),

            // Description
            Container(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                page.description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.6,
                  color: Colors.white.withOpacity(0.9),
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Model
class OnboardingPage {
  final String title;
  final String description;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentColor;

  OnboardingPage({
    required this.title,
    required this.description,
    required this.icon,
    required this.gradientColors,
    required this.accentColor,
  });
}

// Enhanced mesh gradient painter
class MeshGradientPainter extends CustomPainter {
  final Animation<double> animation;
  final List<Color> colors;

  MeshGradientPainter(this.animation, this.colors) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Create floating orbs
    for (int i = 0; i < 5; i++) {
      final progress = (animation.value + (i * 0.2)) % 1.0;
      final x = size.width * (0.2 + (i * 0.15));
      final y = size.height * (0.3 + sin(progress * pi * 2) * 0.3);
      final radius = 80 + cos(progress * pi * 4) * 20;

      paint.shader = RadialGradient(
        colors: [
          Colors.white.withOpacity(0.15),
          Colors.white.withOpacity(0.0),
        ],
      ).createShader(Rect.fromCircle(center: Offset(x, y), radius: radius));

      canvas.drawCircle(Offset(x, y), radius, paint);
    }

    // Subtle particle layer
    paint.shader = null;
    paint.color = Colors.white.withOpacity(0.06);
    for (int i = 0; i < 40; i++) {
      final dx = (size.width * ((i * 7) % 10) / 10) +
          sin(animation.value * pi * 2 + i) * 30;
      final dy = (size.height * ((i * 3) % 10) / 10) +
          cos(animation.value * pi * 2 + i) * 30;
      final radius = 1.5 + sin(animation.value * 6 * pi + i) * 1;
      canvas.drawCircle(Offset(dx, dy), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant MeshGradientPainter oldDelegate) => true;
}
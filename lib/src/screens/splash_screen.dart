import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  /// Callback to notify the parent when the animation is complete.
  final VoidCallback onInitializationComplete;

  const SplashScreen({super.key, required this.onInitializationComplete});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _gridController;
  late AnimationController _strikeController;
  late AnimationController _bingoController;
  late AnimationController _rotateController;
  late AnimationController _fadeInController;
  late AnimationController _heartBeatController;

  List<int> numbers = [];
  List<bool> revealed = [];
  List<int> selectedIndices = [];
  bool showBingo = false;
  bool showMadeWithLove = false;

  @override
  void initState() {
    super.initState();

    // Generate random numbers 1-25
    numbers = List.generate(25, (i) => i + 1)..shuffle();
    revealed = List.filled(25, false);

    _gridController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _strikeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _bingoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _fadeInController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _heartBeatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _startAnimation();
  }

  Future<void> _startAnimation() async {
    // Step 1: Reveal grid cells with a wave pattern (more dynamic)
    for (int i = 0; i < 25; i++) {
      await Future.delayed(const Duration(milliseconds: 25));
      if (mounted) {
        setState(() {
          revealed[i] = true;
        });
      }
    }

    await Future.delayed(const Duration(milliseconds: 300));

    // Step 2: Select diagonal line
    if (mounted) {
      setState(() {
        selectedIndices = [0, 6, 12, 18, 24]; // Diagonal
      });
    }

    // Step 3: Strike animation (with bounce)
    await Future.delayed(const Duration(milliseconds: 200));
    if (mounted) {
      await _strikeController.forward();
    }

    // Step 4: Show BINGO text with rotation and scale
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) {
      setState(() {
        showBingo = true;
      });
    }

    _rotateController.repeat();
    if (mounted) await _bingoController.forward();

    // Step 5: Show "Made with Love" text
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) {
      setState(() {
        showMadeWithLove = true;
      });
      await _fadeInController.forward();
      _heartBeatController.repeat(reverse: true);
    }

    // Wait before finishing
    await Future.delayed(const Duration(milliseconds: 1500));

    // Final Step: Signal that the animation is complete
    if (mounted) {
      widget.onInitializationComplete();
    }
  }

  @override
  void dispose() {
    _gridController.dispose();
    _strikeController.dispose();
    _bingoController.dispose();
    _rotateController.dispose();
    _fadeInController.dispose();
    _heartBeatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.gradientColors,
          ),
        ),
        child: Stack(
          children: [
            // Animated background particles with varying speeds
            ...List.generate(30, (index) {
              return AnimatedBuilder(
                animation: _rotateController,
                builder: (context, child) {
                  final speedMultiplier = 1 + (index % 3) * 0.5;
                  final offset = _rotateController.value * 2 * pi * speedMultiplier + (index * 0.4);
                  final radius = 80 + (index % 5) * 20;
                  final x = MediaQuery.of(context).size.width / 2 +
                      cos(offset) * radius;
                  final y = MediaQuery.of(context).size.height / 2 +
                      sin(offset) * radius;
                  return Positioned(
                    left: x,
                    top: y,
                    child: Opacity(
                      opacity: 0.2 + (index % 3) * 0.1,
                      child: Container(
                        width: 4 + (index % 3) * 2,
                        height: 4 + (index % 3) * 2,
                        decoration: BoxDecoration(
                          color: theme.primaryTextColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: theme.primaryTextColor.withOpacity(0.4),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),

            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // BINGO Grid
                  SizedBox(
                    width: 280,
                    height: 280,
                    child: Stack(
                      children: [
                        // Grid cells with improved animation
                        GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 4,
                          ),
                          itemCount: 25,
                          itemBuilder: (context, index) {
                            final isSelected = selectedIndices.contains(index);
                            final isRevealed = revealed[index];

                            return AnimatedScale(
                              scale: isRevealed ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.elasticOut,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeInOut,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? theme.markedCellColor
                                      : theme.unmarkedCellColor,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: isSelected
                                      ? [
                                    BoxShadow(
                                      color: theme.markedCellColor
                                          .withOpacity(0.6),
                                      blurRadius: 20,
                                      spreadRadius: 3,
                                    ),
                                    BoxShadow(
                                      color: theme.markedCellColor
                                          .withOpacity(0.3),
                                      blurRadius: 40,
                                      spreadRadius: 6,
                                    ),
                                  ]
                                      : [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 300),
                                    style: TextStyle(
                                      color: theme.primaryTextColor,
                                      fontSize: isSelected ? 22 : 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    child: Text(numbers[index].toString()),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        // Strike-through line with glow effect
                        if (selectedIndices.isNotEmpty)
                          AnimatedBuilder(
                            animation: _strikeController,
                            builder: (context, child) {
                              return CustomPaint(
                                size: const Size(280, 280),
                                painter: StrikePainter(
                                  progress: Curves.easeInOut.transform(_strikeController.value),
                                  color: theme.strikeThroughColor,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 60),

                  // BINGO Text with improved animation
                  if (showBingo)
                    AnimatedBuilder(
                      animation: _bingoController,
                      builder: (context, child) {
                        final bounceValue = Curves.elasticOut.transform(_bingoController.value);
                        return Transform.scale(
                          scale: bounceValue,
                          child: Opacity(
                            opacity: _bingoController.value,
                            child: AnimatedBuilder(
                              animation: _rotateController,
                              builder: (context, child) {
                                return Transform.rotate(
                                  angle: sin(_rotateController.value * 2 * pi) * 0.08,
                                  child: ShaderMask(
                                    shaderCallback: (bounds) {
                                      return LinearGradient(
                                        colors: const [
                                          Colors.yellow,
                                          Colors.orange,
                                          Colors.red,
                                          Colors.pink,
                                          Colors.purple,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        stops: [
                                          0.0,
                                          0.25 + sin(_rotateController.value * 2 * pi) * 0.1,
                                          0.5 + cos(_rotateController.value * 2 * pi) * 0.1,
                                          0.75,
                                          1.0,
                                        ],
                                      ).createShader(bounds);
                                    },
                                    child: Text(
                                      'BINGO!',
                                      style: TextStyle(
                                        fontSize: 80,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        letterSpacing: 10,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black.withOpacity(0.3),
                                            blurRadius: 30,
                                            offset: const Offset(0, 6),
                                          ),
                                          Shadow(
                                            color: Colors.orange.withOpacity(0.5),
                                            blurRadius: 50,
                                            offset: const Offset(0, 0),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),

                  if (!showBingo) const SizedBox(height: 120),

                  // Made with Love text
                  if (showMadeWithLove)
                    AnimatedBuilder(
                      animation: _fadeInController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: _fadeInController,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.5),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(
                              parent: _fadeInController,
                              curve: Curves.easeOut,
                            )),
                            child: child,
                          ),
                        );
                      },
                      child: AnimatedBuilder(
                        animation: _heartBeatController,
                        builder: (context, child) {
                          final scale = 1.0 + (_heartBeatController.value * 0.15);
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Made with ',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: theme.primaryTextColor.withOpacity(0.8),
                                  letterSpacing: 1,
                                ),
                              ),
                              Transform.scale(
                                scale: scale,
                                child: ShaderMask(
                                  shaderCallback: (bounds) {
                                    return const LinearGradient(
                                      colors: [
                                        Color(0xFFFF6B6B),
                                        Color(0xFFFF8E8E),
                                        Color(0xFFFFB6B6),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ).createShader(bounds);
                                  },
                                  child: const Icon(
                                    Icons.favorite,
                                    size: 24,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Text(
                                ' by Kuku',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: theme.primaryTextColor.withOpacity(0.8),
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for the diagonal strike line with glow effect.
class StrikePainter extends CustomPainter {
  final double progress;
  final Color color;

  StrikePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    // Draw glow effect
    final glowPaint = Paint()
      ..color = color.withOpacity(0.3)
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    // Draw main line
    final paint = Paint()
      ..color = color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    final startX = size.width * 0.1;
    final startY = size.height * 0.1;
    final endX = size.width * 0.9;
    final endY = size.height * 0.9;

    path.moveTo(startX, startY);
    path.lineTo(
      startX + (endX - startX) * progress,
      startY + (endY - startY) * progress,
    );

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant StrikePainter oldDelegate) {
    return progress != oldDelegate.progress;
  }
}
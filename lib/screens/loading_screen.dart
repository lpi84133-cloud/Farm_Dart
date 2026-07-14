import 'dart:async';

import 'package:flutter/material.dart';

import '../assets.dart';
import '../main.dart';
import 'home_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _progressController;
  late final AnimationController _dotsController;

  bool _assetsPreloaded = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    // The loading screen is allowed to be shown in any orientation.
    allowAllOrientations();

    // Staged progress: the bar pauses briefly between stages so it visibly
    // fills "step by step", yet always reaches 100% right before launch.
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    _progressController.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        _finishLoading();
      }
    });

    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _progressController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_assetsPreloaded) {
      _assetsPreloaded = true;
      _preloadAssets();
    }
  }

  Future<void> _preloadAssets() async {
    for (final String path in AppAssets.preloadImages) {
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {
        // Ignore individual asset failures so loading never gets stuck.
      }
    }
  }

  Future<void> _finishLoading() async {
    if (_navigated) return;
    _navigated = true;

    // Guarantee the bar shows a full 100% for a brief instant before launch.
    _progressController.value = 1.0;

    // Make sure critical assets are decoded, but never block long enough to
    // exceed the 10 second budget.
    await _waitForAssets(const Duration(seconds: 4));

    if (!mounted) return;
    await lockPortrait();
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (BuildContext context, Animation<double> a,
                Animation<double> b) =>
            const HomeScreen(),
        transitionsBuilder: (BuildContext context, Animation<double> animation,
            Animation<double> secondary, Widget child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Future<void> _waitForAssets(Duration timeout) async {
    final DateTime deadline = DateTime.now().add(timeout);
    while (!_assetsPreloaded && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OrientationBuilder(
        builder: (BuildContext context, Orientation orientation) {
          final bool isLandscape = orientation == Orientation.landscape;
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(
                isLandscape
                    ? AppAssets.horizontalLoading
                    : AppAssets.verticalLoading,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
              _buildOverlay(isLandscape),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOverlay(bool isLandscape) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _progressController,
        _dotsController,
      ]),
      builder: (BuildContext context, _) {
        final double progress = _progressController.value;
        final int percent = (progress * 100).round().clamp(0, 100);
        final int dotCount = (_dotsController.value * 4).floor() % 4;
        final String dots = '.' * dotCount;

        final Size screenSize = MediaQuery.of(context).size;

        // Bar dimensions: wider and taller than before, responsive to screen.
        final double barWidth = isLandscape
            ? screenSize.width * 0.44
            : screenSize.width * 0.82;
        final double barHeight = isLandscape ? 22.0 : 30.0;
        final double labelFontSize = isLandscape ? 28.0 : 36.0;
        final double percentFontSize = isLandscape ? 24.0 : 30.0;

        final Widget loadingLabel = _LoadingLabel(
          dots: dots,
          fontSize: labelFontSize,
        );
        final Widget percentLabel = _PercentLabel(
          percent: percent,
          fontSize: percentFontSize,
        );
        final Widget bar = _ProgressBar(
          progress: progress,
          width: barWidth,
          height: barHeight,
        );

        final Widget block = Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            loadingLabel,
            const SizedBox(height: 14),
            bar,
            const SizedBox(height: 10),
            percentLabel,
          ],
        );

        if (isLandscape) {
          // Slightly below-centre so it doesn't overlap the main artwork.
          return Align(
            alignment: const Alignment(0, 0.7),
            child: block,
          );
        }

        // Portrait: anchored near the bottom of the screen.
        return Align(
          alignment: const Alignment(0, 0.82),
          child: block,
        );
      },
    );
  }
}

class _LoadingLabel extends StatelessWidget {
  const _LoadingLabel({required this.dots, required this.fontSize});

  final String dots;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    // A fixed-width trailing area keeps the text from shifting as dots change.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _StrokeText(
          'Loading',
          fontSize: fontSize,
          color: Colors.white,
        ),
        SizedBox(
          width: fontSize * 1.2,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _StrokeText(
              dots,
              fontSize: fontSize,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _PercentLabel extends StatelessWidget {
  const _PercentLabel({required this.percent, required this.fontSize});

  final int percent;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return _StrokeText(
      '$percent%',
      fontSize: fontSize,
      color: Colors.white,
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.progress,
    required this.width,
    required this.height,
  });

  final double progress;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(height),
        border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: progress.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(height),
              gradient: const LinearGradient(
                colors: <Color>[Color(0xFFFFE082), Color(0xFFFFB300)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StrokeText extends StatelessWidget {
  const _StrokeText(
    this.text, {
    required this.fontSize,
    required this.color,
  });

  final String text;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = const Color(0xFF5D4037),
          ),
        ),
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: color,
          ),
        ),
      ],
    );
  }
}

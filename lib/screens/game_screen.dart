import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../assets.dart';
import '../widgets/farm_button.dart';

/// The number of successful rounds required to reach the Finish Nest.
const int kWinLevel = 8;

enum GamePhase {
  intro,
  peek,
  shuffling,
  ready,
  resolving,
  gameOver,
  finished,
}

class _Bale {
  _Bale(this.id, this.slot);
  final int id;
  int slot;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final Random _random = Random();

  int _level = 1;
  int _best = 0;
  GamePhase _phase = GamePhase.intro;

  List<_Bale> _bales = <_Bale>[];
  int _eggBaleId = 0;
  int _pickedBaleId = -1;
  bool _lastPickCorrect = false;

  String _hint = 'Tap to start';

  /// Invalidates in-flight async sequences when the level changes / disposes.
  int _seq = 0;

  int get _baleCount => min(3 + (_level ~/ 2), 5);
  // Fewer swaps at the start; ramps up with level.
  int get _shuffleCount => min(1 + _level, 8);
  // Level 1 ≈ 700 ms per swap; gets faster each level, floors at 280 ms.
  Duration get _shuffleStep =>
      Duration(milliseconds: max(700 - _level * 40, 280));
  // Level 1 ≈ 2.2 s to see the egg; shrinks to 900 ms at high levels.
  Duration get _peekDuration =>
      Duration(milliseconds: max(2200 - _level * 120, 900));

  @override
  void dispose() {
    _seq++;
    super.dispose();
  }

  void _startLevel() {
    final int mySeq = ++_seq;
    final int count = _baleCount;
    _bales = List<_Bale>.generate(count, (int i) => _Bale(i, i));
    _eggBaleId = _random.nextInt(count);
    _pickedBaleId = -1;

    setState(() {
      _phase = GamePhase.peek;
      _hint = 'Watch the golden egg!';
    });

    _runSequence(mySeq);
  }

  Future<void> _runSequence(int mySeq) async {
    // Peek: the egg is visible on top of its bale.
    await Future<void>.delayed(_peekDuration);
    if (!_alive(mySeq)) return;

    setState(() {
      _phase = GamePhase.shuffling;
      _hint = 'Keep your eye on it...';
    });

    // Shuffle: swap random pairs of bales.
    for (int i = 0; i < _shuffleCount; i++) {
      if (!_alive(mySeq)) return;
      _swapTwoBales();
      setState(() {});
      await Future<void>.delayed(_shuffleStep);
    }
    if (!_alive(mySeq)) return;

    setState(() {
      _phase = GamePhase.ready;
      _hint = 'Where is the golden egg? Tap a hay bale!';
    });
  }

  bool _alive(int mySeq) => mounted && mySeq == _seq;

  void _swapTwoBales() {
    if (_bales.length < 2) return;
    final int a = _random.nextInt(_bales.length);
    int b = _random.nextInt(_bales.length);
    while (b == a) {
      b = _random.nextInt(_bales.length);
    }
    final int tmp = _bales[a].slot;
    _bales[a].slot = _bales[b].slot;
    _bales[b].slot = tmp;
  }

  Future<void> _onBaleTapped(_Bale bale) async {
    if (_phase != GamePhase.ready) return;
    final int mySeq = ++_seq;

    _pickedBaleId = bale.id;
    _lastPickCorrect = bale.id == _eggBaleId;

    setState(() {
      _phase = GamePhase.resolving;
      _hint = _lastPickCorrect ? 'Great! Golden egg found!' : 'Oops! Wrong bale';
    });

    // Give the chicken time to jump and the reveal to play.
    await Future<void>.delayed(const Duration(milliseconds: 1150));
    if (!_alive(mySeq)) return;

    if (_lastPickCorrect) {
      final int reached = _level;
      if (reached >= kWinLevel) {
        setState(() {
          _best = max(_best, reached);
          _phase = GamePhase.finished;
          _hint = 'You reached the Finish Nest!';
        });
      } else {
        setState(() {
          _level = reached + 1;
          _best = max(_best, _level - 1);
        });
        _startLevel();
      }
    } else {
      setState(() {
        _best = max(_best, _level - 1);
        _phase = GamePhase.gameOver;
      });
    }
  }

  void _restartGame() {
    setState(() {
      _level = 1;
      _phase = GamePhase.intro;
      _hint = 'Tap to start';
    });
  }

  // --- Layout helpers -------------------------------------------------------

  double _slotX(int slot, int count, double width) {
    return (slot + 1) / (count + 1) * width;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(AppAssets.background, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x33000000), Colors.transparent],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                _buildHud(),
                Expanded(child: _buildPlayField()),
              ],
            ),
          ),
          if (_phase == GamePhase.gameOver) _buildGameOverOverlay(),
          if (_phase == GamePhase.finished) _buildWinOverlay(),
        ],
      ),
    );
  }

  Widget _buildHud() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: <Widget>[
          _RoundIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const Spacer(),
          _HudChip(label: 'LEVEL', value: '$_level/$kWinLevel'),
          const SizedBox(width: 10),
          _HudChip(label: 'BEST', value: '$_best'),
        ],
      ),
    );
  }

  Widget _buildPlayField() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final int count = _bales.isEmpty ? _baleCount : _bales.length;

        final double baleSize =
            min(w / (count + 0.6), 120).clamp(60, 120).toDouble();
        final double rowCenterY = h * 0.46;
        final double eggSize = baleSize * 0.72;

        final double chickenW = (w * 0.34).clamp(110, 170).toDouble();
        final double chickenH = chickenW;
        final double chickenIdleTop = h - chickenH * 0.9;
        final double chickenIdleLeft = w / 2 - chickenW / 2;

        final bool jumping = _phase == GamePhase.resolving;
        final _Bale? pickedBale = _pickedBaleId >= 0
            ? _bales.firstWhere((b) => b.id == _pickedBaleId,
                orElse: () => _bales.first)
            : null;

        double chickenTop = chickenIdleTop;
        double chickenLeft = chickenIdleLeft;
        if (jumping && pickedBale != null) {
          chickenLeft =
              _slotX(pickedBale.slot, count, w) - chickenW / 2;
          chickenTop = rowCenterY - chickenH * 0.62;
        }

        final _Bale? eggBale = _bales.isNotEmpty
            ? _bales.firstWhere((b) => b.id == _eggBaleId,
                orElse: () => _bales.first)
            : null;

        // The egg is visible during peek and again on reveal (resolving).
        final bool showEgg = eggBale != null &&
            (_phase == GamePhase.peek || _phase == GamePhase.resolving);

        final bool showCrow = _phase == GamePhase.resolving &&
            !_lastPickCorrect &&
            pickedBale != null;

        final List<Widget> children = <Widget>[];

        // Scarecrow decoration in the top-right of the field.
        children.add(Positioned(
          right: -baleSize * 0.15,
          top: -baleSize * 0.1,
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.9,
              child: Image.asset(AppAssets.scarecrow, height: baleSize * 1.15),
            ),
          ),
        ));

        // Hay bales.
        for (final _Bale bale in _bales) {
          final double left = _slotX(bale.slot, count, w) - baleSize / 2;
          final double top = rowCenterY - baleSize / 2;
          children.add(AnimatedPositioned(
            key: ValueKey<int>(bale.id),
            duration: _phase == GamePhase.shuffling
                ? _shuffleStep
                : const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            left: left,
            top: top,
            width: baleSize,
            height: baleSize,
            child: GestureDetector(
              onTap: () => _onBaleTapped(bale),
              child: Image.asset(AppAssets.hayBale, fit: BoxFit.contain),
            ),
          ));
        }

        // Golden egg (peek + reveal) sitting on top of its bale.
        if (showEgg) {
          final double eggLeft = _slotX(eggBale.slot, count, w) - eggSize / 2;
          final double eggTop = rowCenterY - baleSize / 2 - eggSize * 0.72;
          children.add(AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            left: eggLeft,
            top: eggTop,
            width: eggSize,
            height: eggSize,
            child: IgnorePointer(
              child: Image.asset(AppAssets.goldenEgg, fit: BoxFit.contain),
            ),
          ));
        }

        // Crow appears over the wrong bale on a miss.
        if (showCrow) {
          final double crowLeft =
              _slotX(pickedBale.slot, count, w) - baleSize * 0.5;
          final double crowTop = rowCenterY - baleSize * 1.1;
          children.add(Positioned(
            left: crowLeft,
            top: crowTop,
            width: baleSize,
            height: baleSize,
            child: IgnorePointer(
              child: Image.asset(AppAssets.crow, fit: BoxFit.contain),
            ),
          ));
        }

        // Chicken.
        children.add(AnimatedPositioned(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
          left: chickenLeft,
          top: chickenTop,
          width: chickenW,
          height: chickenH,
          child: IgnorePointer(
            child: Image.asset(AppAssets.chicken, fit: BoxFit.contain),
          ),
        ));

        // Hint banner.
        children.add(Positioned(
          left: 16,
          right: 16,
          top: 6,
          child: IgnorePointer(child: _HintBanner(text: _hint)),
        ));

        // Tap-to-start overlay for the intro phase.
        if (_phase == GamePhase.intro) {
          children.add(Positioned.fill(
            child: GestureDetector(
              onTap: _startLevel,
              child: Container(
                color: Colors.black.withValues(alpha: 0.15),
                alignment: Alignment.center,
                child: const _StartCard(),
              ),
            ),
          ));
        }

        return Stack(clipBehavior: Clip.none, children: children);
      },
    );
  }

  Widget _buildGameOverOverlay() {
    return _CenterOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Image.asset(AppAssets.crow, height: 110),
          const SizedBox(height: 10),
          const Text(
            'Wrong Bale!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'You reached level $_level\nBest: $_best',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 22),
          FarmButton(
            label: 'PLAY AGAIN',
            icon: Icons.refresh_rounded,
            color: const Color(0xFF43A047),
            onPressed: _restartGame,
          ),
          const SizedBox(height: 12),
          FarmButton(
            label: 'HOME',
            icon: Icons.home_rounded,
            color: const Color(0xFF00897B),
            compact: true,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  Widget _buildWinOverlay() {
    return _CenterOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Image.asset(AppAssets.finishNest, height: 160),
              Image.asset(AppAssets.goldenEgg, height: 72),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'You Win!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'The golden egg is safe in the Finish Nest!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 22),
          FarmButton(
            label: 'PLAY AGAIN',
            icon: Icons.refresh_rounded,
            color: const Color(0xFF43A047),
            onPressed: _restartGame,
          ),
          const SizedBox(height: 12),
          FarmButton(
            label: 'HOME',
            icon: Icons.home_rounded,
            color: const Color(0xFF00897B),
            compact: true,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class _HudChip extends StatelessWidget {
  const _HudChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF5D4037), width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6D4C41),
              letterSpacing: 1,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF3E2723),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF5D4037), width: 2),
        ),
        child: Icon(icon, color: const Color(0xFF3E2723)),
      ),
    );
  }
}

class _HintBanner extends StatelessWidget {
  const _HintBanner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF5D4037), width: 3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Image.asset(AppAssets.goldenEgg, height: 70),
          const SizedBox(height: 12),
          const Text(
            'Find the Golden Egg',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF3E2723),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Watch which hay bale hides the egg,\nthen tap it after the shuffle.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Color(0xFF5D4037)),
          ),
          const SizedBox(height: 16),
          const Text(
            'TAP TO START',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFF43A047),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterOverlay extends StatelessWidget {
  const _CenterOverlay({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: SingleChildScrollView(child: child),
    );
  }
}

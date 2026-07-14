import 'package:flutter/material.dart';

import '../assets.dart';
import '../widgets/farm_button.dart';
import 'game_screen.dart';
import 'web_page_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(AppAssets.background, fit: BoxFit.cover),
          // Soft dark gradient at the bottom for button readability.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0x66000000)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: <Widget>[
                  const Spacer(flex: 3),
                  Image.asset(AppAssets.gameName, height: 250),
                  const Spacer(flex: 3),
                  FarmButton(
                    label: 'PLAY',
                    icon: Icons.play_arrow_rounded,
                    color: const Color(0xFF43A047),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const GameScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FarmButton(
                          label: 'PRIVACY',
                          icon: Icons.privacy_tip_rounded,
                          color: const Color(0xFF00897B),
                          compact: true,
                          onPressed: () => _openPrivacy(context),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: FarmButton(
                          label: 'SUPPORT',
                          icon: Icons.support_agent_rounded,
                          color: const Color(0xFFF57C00),
                          compact: true,
                          onPressed: () => _openSupport(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openPrivacy(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const WebPageScreen(
          title: 'Privacy Policy',
          url: AppUrls.privacyPolicy,
          fallbackAsset: AppAssets.privacyPolicyAsset,
        ),
      ),
    );
  }

  void _openSupport(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const WebPageScreen(
          title: 'Support',
          url: AppUrls.support,
          fallbackAsset: AppAssets.supportAsset,
        ),
      ),
    );
  }
}

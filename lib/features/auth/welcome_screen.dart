import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'signin_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            Expanded(
              flex: 6,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withAlpha((0.3 * 255).toInt()),
                        boxShadow: [
                          BoxShadow(
                            color: colorSoftPeach.withAlpha((0.5 * 255).toInt()),
                            blurRadius: 40,
                            spreadRadius: 10,
                          )
                        ],
                      ),
                      child: const Icon(Icons.coffee_rounded, size: 80, color: colorDarkBrown),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Bean2Cup',
                      style: TextStyle(fontSize: 42, color: colorDarkBrown, fontWeight: FontWeight.w900, letterSpacing: -1),
                    )
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: buildGlassCard(
                margin: const EdgeInsets.only(left: 24, right: 24, bottom: 40),
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Craft your perfect cup,\nshare it with the world.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: colorDarkBrown, height: 1.3),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(width: 24, height: 6, decoration: BoxDecoration(color: colorDarkBrown, borderRadius: BorderRadius.circular(4))),
                            const SizedBox(width: 4),
                            Container(width: 6, height: 6, decoration: BoxDecoration(color: colorWarmGray.withAlpha((0.5 * 255).toInt()), shape: BoxShape.circle)),
                            const SizedBox(width: 4),
                            Container(width: 6, height: 6, decoration: BoxDecoration(color: colorWarmGray.withAlpha((0.5 * 255).toInt()), shape: BoxShape.circle)),
                          ],
                        ),
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: colorDarkBrown.withAlpha((0.3 * 255).toInt()), blurRadius: 12, offset: const Offset(0, 4))
                            ],
                          ),
                          child: FloatingActionButton(
                            backgroundColor: colorDarkBrown,
                            elevation: 0,
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SignInScreen())),
                            child: const Icon(Icons.arrow_forward_ios_rounded, color: colorLightPeach, size: 20),
                          ),
                        )
                      ],
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
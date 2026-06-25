import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/onboarding_provider.dart';

class OnboardingProgress extends StatelessWidget {
  const OnboardingProgress({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<OnboardingProvider>(
      builder: (context, provider, child) {
        return LinearProgressIndicator(
          value: provider.progress,
          backgroundColor: Colors.grey.shade300,
          color: Colors.deepPurple,
          minHeight: 4,
        );
      },
    );
  }
}
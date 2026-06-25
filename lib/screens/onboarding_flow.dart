import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/onboarding_provider.dart';
import 'onboardingBasicInfo.dart';
import 'onboardingBioScreen.dart';
import 'onboardingInterests.dart';
import 'onboarding_lifestyle.dart';
import 'onboarding_personality.dart';
import 'onboarding_fun_questions.dart';
import 'onboarding_photos.dart';
import 'onboarding_preferences_screen.dart';

class OnboardingFlow extends StatelessWidget {
  const OnboardingFlow({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OnboardingProvider(),
      child: const _OnboardingFlowContent(),
    );
  }
}

class _OnboardingFlowContent extends StatelessWidget {
  const _OnboardingFlowContent();

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<OnboardingProvider>(context);
    // Determine which screen to show based on currentStep
    Widget currentScreen;
    switch (provider.currentStep) {
      case 0:
        currentScreen = const OnboardingBasicInfo();
        break;
      case 1:
        currentScreen = const OnboardingBioScreen();
        break;
      case 2:
        currentScreen = const OnboardingInterests();
        break;
      case 3:
        currentScreen = const OnboardingLifestyle();
        break;
      case 4:
        currentScreen = const OnboardingPersonality();
        break;
      case 5:
        currentScreen = const OnboardingFunQuestions();
        break;
      case 6:
        currentScreen = const OnboardingPhotos();
        break;
      case 7:
        currentScreen = const OnboardingPreferencesScreen();
        break;
      default:
        currentScreen = const OnboardingBasicInfo();
    }
    // Animate between screens using AnimatedSwitcher
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.3, 0), end: Offset.zero).animate(animation),
            child: child,
          ),
        );
      },
      child: currentScreen,
    );
  }
}
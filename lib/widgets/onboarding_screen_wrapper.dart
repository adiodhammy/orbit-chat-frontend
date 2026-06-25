import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/onboarding_provider.dart';
import 'onboarding_progress.dart';

class OnboardingScreenWrapper extends StatelessWidget {
  final Widget child;
  final String title;
  final VoidCallback? onNext;
  final VoidCallback? onFinish;
  final bool showBack;
  final bool isLoading; // ✅ new

  const OnboardingScreenWrapper({
    super.key,
    required this.child,
    required this.title,
    this.onNext,
    this.onFinish,
    this.showBack = true,
    this.isLoading = false, // default
  });

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<OnboardingProvider>(context);
    final isLast = provider.isLastStep;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.deepPurple.shade50,
              Colors.pink.shade50,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const OnboardingProgress(),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    if (showBack && !provider.isFirstStep)
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => provider.previous(),
                      ),
                    const Spacer(),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => provider.skip(),
                        child: const Text(
                          'Skip',
                          style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: child,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : (isLast ? onFinish : onNext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            isLast ? 'Finish' : 'Next',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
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
}
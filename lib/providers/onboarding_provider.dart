import 'package:flutter/material.dart';

class OnboardingProvider extends ChangeNotifier {
  int _currentStep = 0;
  final int totalSteps = 8;

  int get currentStep => _currentStep;
  double get progress => (_currentStep + 1) / totalSteps;

  bool get isFirstStep => _currentStep == 0;
  bool get isLastStep => _currentStep == totalSteps - 1;

  void next() {
    if (_currentStep < totalSteps - 1) {
      _currentStep++;
      notifyListeners();
    }
  }

  void previous() {
    if (_currentStep > 0) {
      _currentStep--;
      notifyListeners();
    }
  }

  void skip() {
    // Skip only the current page – go to next
    if (_currentStep < totalSteps - 1) {
      _currentStep++;
      notifyListeners();
    }
  }

  void goToStep(int index) {
    if (index >= 0 && index < totalSteps) {
      _currentStep = index;
      notifyListeners();
    }
  }

  void reset() {
    _currentStep = 0;
    notifyListeners();
  }
}
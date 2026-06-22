import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../config/api_config.dart';
import 'onboarding_personality.dart';

class OnboardingLifestyle extends StatefulWidget {
  const OnboardingLifestyle({super.key});

  @override
  State<OnboardingLifestyle> createState() => _OnboardingLifestyleState();
}

class _OnboardingLifestyleState extends State<OnboardingLifestyle> {
  String? _drinking;
  String? _smoking;
  String? _exercise;
  String? _pets;
  bool _isLoading = false;

  final List<String> _drinkingOptions = ['Never', 'Occasionally', 'Socially', 'Frequently'];
  final List<String> _smokingOptions = ['Non-smoker', 'Social smoker', 'Occasionally', 'Frequently', 'Trying to quit'];
  final List<String> _exerciseOptions = ['Every day', 'Often', 'Sometimes', 'Rarely', 'Never'];
  final List<String> _petOptions = ['Dog', 'Cat', 'Bird', 'Fish', 'Other', 'No pets'];

  Future<void> _saveAndContinue() async {
    if (_drinking == null || _smoking == null || _exercise == null || _pets == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please answer all questions.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final userId = await AuthService.getUserId();
    final token = await AuthService.getToken();
    if (userId == null || token == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/users/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'drinking': _drinking,
          'smoking': _smoking,
          'exercise': _exercise,
          'pets': _pets,
        }),
      );

      setState(() => _isLoading = false);

      if (response.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OnboardingPersonality()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save. Please try again.')),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Network error. Please try again.')),
      );
    }
  }

  Widget _buildQuestion(String label, String? value, List<String> options, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: options.map((option) {
            final isSelected = value == option;
            return ChoiceChip(
              label: Text(option),
              selected: isSelected,
              onSelected: (selected) => onChanged(selected ? option : null),
              selectedColor: Theme.of(context).primaryColor,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lifestyle'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tell us about your lifestyle',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 24),
              _buildQuestion('Do you drink alcohol?', _drinking, _drinkingOptions, (val) => setState(() => _drinking = val)),
              _buildQuestion('Do you smoke?', _smoking, _smokingOptions, (val) => setState(() => _smoking = val)),
              _buildQuestion('Do you exercise?', _exercise, _exerciseOptions, (val) => setState(() => _exercise = val)),
              _buildQuestion('Do you have pets?', _pets, _petOptions, (val) => setState(() => _pets = val)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveAndContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
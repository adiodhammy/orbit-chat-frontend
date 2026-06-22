import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../config/api_config.dart';
import 'onboarding_fun_questions.dart';

class OnboardingPersonality extends StatefulWidget {
  const OnboardingPersonality({super.key});

  @override
  State<OnboardingPersonality> createState() => _OnboardingPersonalityState();
}

class _OnboardingPersonalityState extends State<OnboardingPersonality> {
  String? _communicationStyle;
  String? _loveLanguage;
  String? _personalityType;
  bool _isLoading = false;

  final List<String> _communicationStyles = [
    'Big texter',
    'Phone caller',
    'Video caller',
    'Better in person',
    'Quiet person'
  ];

  final List<String> _loveLanguages = [
    'Quality time',
    'Words of affirmation',
    'Physical touch',
    'Receiving gifts',
    'Acts of service'
  ];

  final List<String> _personalityTypes = ['Introvert', 'Extrovert', 'Ambivert'];

  Future<void> _saveAndContinue() async {
    if (_communicationStyle == null || _loveLanguage == null || _personalityType == null) {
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
          'communicationStyle': _communicationStyle,
          'loveLanguage': _loveLanguage,
          'personalityType': _personalityType,
        }),
      );

      setState(() => _isLoading = false);

      if (response.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OnboardingFunQuestions()),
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
        title: const Text('Personality'),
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
                'Your personality matters',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 24),
              _buildQuestion('Communication style', _communicationStyle, _communicationStyles, (val) => setState(() => _communicationStyle = val)),
              _buildQuestion('Love language', _loveLanguage, _loveLanguages, (val) => setState(() => _loveLanguage = val)),
              _buildQuestion('What best describes you?', _personalityType, _personalityTypes, (val) => setState(() => _personalityType = val)),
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
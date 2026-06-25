import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_screen_wrapper.dart';

class OnboardingFunQuestions extends StatefulWidget {
  const OnboardingFunQuestions({super.key});

  @override
  State<OnboardingFunQuestions> createState() => _OnboardingFunQuestionsState();
}

class _OnboardingFunQuestionsState extends State<OnboardingFunQuestions> {
  String? _idealFirstDate;
  String? _weekendActivity;
  String? _zodiacSign;
  bool _isLoading = false;

  final List<String> _firstDateOptions = [
    'Dinner',
    'Coffee',
    'Beach walk',
    'Movie',
    'Road trip',
    'Picnic'
  ];

  final List<String> _weekendOptions = [
    'Relaxing at home',
    'Hanging out with friends',
    'Sports',
    'Traveling',
    'Shopping'
  ];

  final List<String> _zodiacSigns = [
    'Aries', 'Taurus', 'Gemini', 'Cancer',
    'Leo', 'Virgo', 'Libra', 'Scorpio',
    'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces'
  ];

  Future<void> _saveAndNext() async {
    if (_idealFirstDate == null || _weekendActivity == null || _zodiacSign == null) {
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
          'idealFirstDate': _idealFirstDate,
          'weekendActivity': _weekendActivity,
          'zodiacSign': _zodiacSign,
        }),
      );

      setState(() => _isLoading = false);

      if (response.statusCode == 200) {
        // ✅ Move to next step using provider
        Provider.of<OnboardingProvider>(context, listen: false).next();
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
    return OnboardingScreenWrapper(
      title: 'Fun Questions',
      onNext: _saveAndNext,
      isLoading: _isLoading,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A few fun questions',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 24),
            _buildQuestion('Ideal first date', _idealFirstDate, _firstDateOptions, (val) => setState(() => _idealFirstDate = val)),
            _buildQuestion('Favorite weekend activity', _weekendActivity, _weekendOptions, (val) => setState(() => _weekendActivity = val)),
            _buildQuestion('Your zodiac sign', _zodiacSign, _zodiacSigns, (val) => setState(() => _zodiacSign = val)),
          ],
        ),
      ),
    );
  }
}
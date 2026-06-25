import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_screen_wrapper.dart';
import 'feed_screen.dart';

class OnboardingPreferencesScreen extends StatefulWidget {
  const OnboardingPreferencesScreen({super.key});

  @override
  State<OnboardingPreferencesScreen> createState() => _OnboardingPreferencesScreenState();
}

class _OnboardingPreferencesScreenState extends State<OnboardingPreferencesScreen> {
  int _minAge = 18;
  int _maxAge = 99;
  int _maxDistance = 100;
  String _preferredGender = 'All';
  bool _isSaving = false;

  final List<String> _genderOptions = ['All', 'Male', 'Female'];

  Future<void> _saveAndFinish() async {
  setState(() => _isSaving = true);

  final token = await AuthService.getToken();

  if (token == null) {
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please login again')),
    );
    return;
  }

  try {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/preferences'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'minAge': _minAge,
        'maxAge': _maxAge,
        'maxDistance': _maxDistance,
        'preferredGender': _preferredGender,
      }),
    );

    setState(() => _isSaving = false);

    if (response.statusCode == 200 ||
        response.statusCode == 201) {
      await AuthService.markOnboardingComplete();

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const FeedScreen(),
          ),
          (route) => false,
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to save preferences.',
          ),
        ),
      );
    }
  } catch (e) {
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error: $e'),
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return OnboardingScreenWrapper(
      title: 'Your Preferences',
      onFinish: _saveAndFinish, // ✅ use onFinish
      isLoading: _isSaving,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Age Range',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              Expanded(
                child: Text('Min: $_minAge'),
              ),
              Expanded(
                child: Slider(
                  value: _minAge.toDouble(),
                  min: 18,
                  max: _maxAge.toDouble(),
                  divisions: 81,
                  onChanged: (value) {
                    setState(() => _minAge = value.toInt());
                  },
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text('Max: $_maxAge'),
              ),
              Expanded(
                child: Slider(
                  value: _maxAge.toDouble(),
                  min: _minAge.toDouble(),
                  max: 99,
                  divisions: 81,
                  onChanged: (value) {
                    setState(() => _maxAge = value.toInt());
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Max Distance (km)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          Slider(
            value: _maxDistance.toDouble(),
            min: 10,
            max: 300,
            divisions: 29,
            onChanged: (value) {
              setState(() => _maxDistance = value.toInt());
            },
          ),
          Text('$_maxDistance km'),
          const SizedBox(height: 24),
          const Text(
            'Preferred Gender',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          DropdownButton<String>(
            value: _preferredGender,
            isExpanded: true,
            items: _genderOptions.map((gender) {
              return DropdownMenuItem(
                value: gender,
                child: Text(gender),
              );
            }).toList(),
            onChanged: (value) {
              setState(() => _preferredGender = value!);
            },
          ),
        ],
      ),
    );
  }
}
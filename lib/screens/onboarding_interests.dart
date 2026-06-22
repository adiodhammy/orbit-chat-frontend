import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../config/api_config.dart';
import 'onboarding_photos.dart';

class OnboardingInterests extends StatefulWidget {
  const OnboardingInterests({super.key});

  @override
  State<OnboardingInterests> createState() => _OnboardingInterestsState();
}

class _OnboardingInterestsState extends State<OnboardingInterests> {
  final List<String> _selectedInterests = [];
  bool _isLoading = false;

  final Map<String, List<String>> _interestCategories = {
    'Sports': ['Football', 'Basketball', 'Volleyball', 'Tennis', 'Swimming', 'Gym', 'Running'],
    'Entertainment': ['Movies', 'Music', 'Comedy', 'Anime', 'Gaming'],
    'Technology': ['Coding', 'AI', 'Web3', 'Startups', 'Gadgets'],
    'Lifestyle': ['Travel', 'Cooking', 'Fashion', 'Photography', 'Reading'],
    'Business': ['Entrepreneurship', 'Investing', 'Trading', 'Marketing'],
  };

  void _toggleInterest(String interest) {
    setState(() {
      if (_selectedInterests.contains(interest)) {
        _selectedInterests.remove(interest);
      } else {
        _selectedInterests.add(interest);
      }
    });
  }

  Future<void> _saveAndContinue() async {
    if (_selectedInterests.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least 5 interests.')),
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
          'interests': _selectedInterests.join(','),
        }),
      );

      setState(() => _isLoading = false);

      if (response.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OnboardingPhotos()),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Interests'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select at least 5 interests',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: _selectedInterests.length >= 5 ? Colors.green : Theme.of(context).primaryColor,
              ),
            ),
            Text('Selected: ${_selectedInterests.length}/5+'),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: _interestCategories.entries.map((entry) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: entry.value.map((interest) {
                            final isSelected = _selectedInterests.contains(interest);
                            return ChoiceChip(
                              label: Text(interest),
                              selected: isSelected,
                              onSelected: (_) => _toggleInterest(interest),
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
                  }).toList(),
                ),
              ),
            ),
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
    );
  }
}
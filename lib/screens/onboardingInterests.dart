import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/onboarding_provider.dart';
import '../services/auth_service.dart';
import '../widgets/onboarding_screen_wrapper.dart';
import 'onboarding_lifestyle.dart';

class OnboardingInterests extends StatefulWidget {
  const OnboardingInterests({super.key});

  @override
  State<OnboardingInterests> createState() => _OnboardingInterestsState();
}

class _OnboardingInterestsState extends State<OnboardingInterests> {
  final List<String> _allInterests = [
    'Football', 'Basketball', 'Volleyball', 'Running', 'Swimming',
    'Comedy', 'Music', 'Coding', 'Web3', 'AI', 'Fashion', 'Investing',
    'Reading', 'Cooking', 'Entrepreneurship', 'Trading', 'Yoga', 'Photography'
  ];
  final List<String> _selectedInterests = [];

  Future<void> _saveAndNext() async {
  if (_selectedInterests.length < 3) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Select at least 3 interests')),
    );
    return;
  }

  final userId = await AuthService.getUserId();
  if (userId == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please log in again')),
    );
    return;
  }

  await AuthService.updateUserProfile(
    userId,
    {'interests': _selectedInterests.join(',')},
  );
  Provider.of<OnboardingProvider>(context, listen: false).next();
}

  @override
  Widget build(BuildContext context) {
    return OnboardingScreenWrapper(
      title: 'Interests',
      onNext: _saveAndNext,
      child: Wrap(
        spacing: 8,
        children: _allInterests.map((interest) {
          final selected = _selectedInterests.contains(interest);
          return FilterChip(
            label: Text(interest),
            selected: selected,
            onSelected: (picked) {
              setState(() {
                if (picked) {
                  _selectedInterests.add(interest);
                } else {
                  _selectedInterests.remove(interest);
                }
              });
            },
          );
        }).toList(),
      ),
    );
  }
}
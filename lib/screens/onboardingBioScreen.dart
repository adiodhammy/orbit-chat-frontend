import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/onboarding_provider.dart';
import '../services/auth_service.dart';
import '../widgets/onboarding_screen_wrapper.dart';
import 'onboardingInterests.dart';

class OnboardingBioScreen extends StatefulWidget {
  const OnboardingBioScreen({super.key});

  @override
  State<OnboardingBioScreen> createState() => _OnboardingBioScreenState();
}

class _OnboardingBioScreenState extends State<OnboardingBioScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bioController = TextEditingController();
  final _educationController = TextEditingController();
  String _occupation = 'Student';
  final _customOccupationController = TextEditingController();
  bool _showCustomOccupation = false;

  Future<void> _saveAndNext() async {
  if (!_formKey.currentState!.validate()) return;

  final userId = await AuthService.getUserId();
  if (userId == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please log in again')),
    );
    return;
  }

  String finalOccupation = _occupation;
  if (_showCustomOccupation) {
    finalOccupation = _customOccupationController.text.trim();
    if (finalOccupation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your occupation')),
      );
      return;
    }
  }

  await AuthService.updateUserProfile(
    userId,
    {
      'bio': _bioController.text.trim(),
      'education': _educationController.text.trim(),
      'occupation': finalOccupation,
    },
  );
  Provider.of<OnboardingProvider>(context, listen: false).next();
}

  @override
  Widget build(BuildContext context) {
    return OnboardingScreenWrapper(
      title: 'Bio & Work',
      onNext: _saveAndNext,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextFormField(
                controller: _bioController,
                decoration: const InputDecoration(labelText: 'Bio'),
                maxLines: 3,
                validator: (v) => v!.isEmpty ? 'Bio required' : null,
              ),
              TextFormField(
                controller: _educationController,
                decoration: const InputDecoration(labelText: 'Education'),
              ),
              DropdownButtonFormField<String>(
                value: _occupation,
                items: const [
                  DropdownMenuItem(value: 'Student', child: Text('Student')),
                  DropdownMenuItem(value: 'Employed', child: Text('Employed')),
                  DropdownMenuItem(value: 'Self-Employed', child: Text('Self-Employed')),
                  DropdownMenuItem(value: 'Business Owner', child: Text('Business Owner')),
                  DropdownMenuItem(value: 'Freelancer', child: Text('Freelancer')),
                  DropdownMenuItem(value: 'Civil Servant', child: Text('Civil Servant')),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (v) {
                  setState(() {
                    _occupation = v!;
                    _showCustomOccupation = (v == 'Other');
                    if (!_showCustomOccupation) _customOccupationController.clear();
                  });
                },
                decoration: const InputDecoration(labelText: 'Occupation'),
              ),
              if (_showCustomOccupation)
                TextFormField(
                  controller: _customOccupationController,
                  decoration: const InputDecoration(labelText: 'Please specify your occupation'),
                  validator: (v) {
                    if (_showCustomOccupation && (v == null || v.isEmpty)) {
                      return 'Please enter your occupation';
                    }
                    return null;
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
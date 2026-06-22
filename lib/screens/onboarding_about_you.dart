import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../config/api_config.dart';
import 'onboarding_lifestyle.dart';

class OnboardingAboutYou extends StatefulWidget {
  const OnboardingAboutYou({super.key});

  @override
  State<OnboardingAboutYou> createState() => _OnboardingAboutYouState();
}

class _OnboardingAboutYouState extends State<OnboardingAboutYou> {
  final _formKey = GlobalKey<FormState>();
  final _bioController = TextEditingController();
  final _schoolController = TextEditingController();
  String? _occupation;
  String? _education;
  bool _isLoading = false;

  final List<String> _occupations = [
    'Student',
    'Business Owner',
    'Civil Servant',
    'Freelancer',
    'Engineer',
    'Teacher',
    'Doctor',
    'Nurse',
    'Lawyer',
    'Accountant',
    'Farmer',
    'Artisan',
    'Other'
  ];

  final List<String> _educationLevels = [
    'Secondary School',
    'Diploma',
    'OND',
    'HND',
    "Bachelor's Degree",
    "Master's Degree",
    'PhD',
    'Other'
  ];

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;
    if (_occupation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your occupation.')),
      );
      return;
    }
    if (_education == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your education level.')),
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
          'bio': _bioController.text.trim(),
          'occupation': _occupation,
          'school': _schoolController.text.trim(),
          'education': _education,
        }),
      );

      setState(() => _isLoading = false);

      if (response.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OnboardingLifestyle()),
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
        title: const Text('About You'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tell us about yourself',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Occupation',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.work),
                  ),
                  value: _occupation,
                  items: _occupations.map((o) {
                    return DropdownMenuItem(value: o, child: Text(o));
                  }).toList(),
                  onChanged: (value) => setState(() => _occupation = value),
                  validator: (value) =>
                      value == null ? 'Please select your occupation' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _schoolController,
                  decoration: const InputDecoration(
                    labelText: 'School / Institution',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.school),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Education Level',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.grading),
                  ),
                  value: _education,
                  items: _educationLevels.map((e) {
                    return DropdownMenuItem(value: e, child: Text(e));
                  }).toList(),
                  onChanged: (value) => setState(() => _education = value),
                  validator: (value) =>
                      value == null ? 'Please select your education level' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _bioController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Tell us about yourself',
                    hintText: 'Share something about who you are...',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.edit),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please write a short bio';
                    }
                    return null;
                  },
                ),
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
      ),
    );
  }
}
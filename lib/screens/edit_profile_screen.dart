import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../config/api_config.dart';
import '../models/user.dart';
import '../widgets/profile_photo_manager.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isSaving = false;
  User? _user;
  List<String> _photos = [];

  final _nameController = TextEditingController();
  final _bioController = TextEditingController();

  String? _interestedIn;
  String? _occupation;
  String? _education;
  String? _drinking;
  String? _smoking;
  String? _exercise;
  String? _pets;
  String? _communicationStyle;
  String? _loveLanguage;
  String? _personalityType;
  String? _idealFirstDate;
  String? _weekendActivity;
  String? _zodiacSign;

  final List<String> _genderOptions = ['Men', 'Women', 'Everyone'];
  final List<String> _occupations = [
    'Student', 'Business Owner', 'Civil Servant', 'Freelancer',
    'Engineer', 'Teacher', 'Doctor', 'Nurse', 'Lawyer',
    'Accountant', 'Farmer', 'Artisan', 'Other'
  ];
  final List<String> _educationLevels = [
    'Secondary School', 'Diploma', 'OND', 'HND',
    "Bachelor's Degree", "Master's Degree", 'PhD', 'Other'
  ];
  final List<String> _drinkingOptions = ['Never', 'Occasionally', 'Socially', 'Frequently'];
  final List<String> _smokingOptions = ['Non-smoker', 'Social smoker', 'Occasionally', 'Frequently', 'Trying to quit'];
  final List<String> _exerciseOptions = ['Every day', 'Often', 'Sometimes', 'Rarely', 'Never'];
  final List<String> _petOptions = ['Dog', 'Cat', 'Bird', 'Fish', 'Other', 'No pets'];
  final List<String> _communicationStyles = [
    'Big texter', 'Phone caller', 'Video caller', 'Better in person', 'Quiet person'
  ];
  final List<String> _loveLanguages = [
    'Quality time', 'Words of affirmation', 'Physical touch', 'Receiving gifts', 'Acts of service'
  ];
  final List<String> _personalityTypes = ['Introvert', 'Extrovert', 'Ambivert'];
  final List<String> _firstDateOptions = ['Dinner', 'Coffee', 'Beach walk', 'Movie', 'Road trip', 'Picnic'];
  final List<String> _weekendOptions = ['Relaxing at home', 'Hanging out with friends', 'Sports', 'Traveling', 'Shopping'];
  final List<String> _zodiacSigns = [
    'Aries', 'Taurus', 'Gemini', 'Cancer',
    'Leo', 'Virgo', 'Libra', 'Scorpio',
    'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces'
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    final userId = await AuthService.getUserId();
    if (userId == null) {
      setState(() => _isLoading = false);
      return;
    }
    final user = await AuthService.getUserProfile(userId);
    if (user != null) {
      _user = user;
      print('Occupation: ${user.occupation}');
      print('Gender: ${user.gender}');
      print('CommunicationStyle: ${user.communicationStyle}');
      print('LoveLanguage: ${user.loveLanguage}');
      print('PersonalityType: ${user.personalityType}');
      _nameController.text = user.name;
      _bioController.text = user.bio ?? '';
      _interestedIn = user.interestedIn;
      _occupation = _occupations.contains(user.occupation)
    ? user.occupation
    : null;
      _education = user.education;
      _drinking = user.drinking;
      _smoking = user.smoking;
      _exercise = user.exercise;
      _pets = user.pets;
      _communicationStyle = user.communicationStyle;
      _loveLanguage = user.loveLanguage;
      _personalityType = user.personalityType;
      _idealFirstDate = user.idealFirstDate;
      _weekendActivity = user.weekendActivity;
      _zodiacSign = user.zodiacSign;
      _photos = user.photos ?? [];
      setState(() => _isLoading = false);
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final token = await AuthService.getToken();
    final userId = await AuthService.getUserId();

    if (token == null || userId == null) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again')),
      );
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
          'name': _nameController.text.trim(),
          'bio': _bioController.text.trim(),
          'interestedIn': _interestedIn,
          'occupation': _occupation,
          'education': _education,
          'drinking': _drinking,
          'smoking': _smoking,
          'exercise': _exercise,
          'pets': _pets,
          'communicationStyle': _communicationStyle,
          'loveLanguage': _loveLanguage,
          'personalityType': _personalityType,
          'idealFirstDate': _idealFirstDate,
          'weekendActivity': _weekendActivity,
          'zodiacSign': _zodiacSign,
          'photos': _photos,
        }),
      );

      setState(() => _isSaving = false);

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
        Navigator.pop(context, true);
      } else {
        final error = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error['error'] ?? 'Failed to update profile')),
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Network error. Please try again.')),
      );
    }
  }

  Widget _buildDropdown<T>({
    required String label,
    required T? value,
    required List<T> items,
    required Function(T?) onChanged,
    String? hint,
  }) {
    return DropdownButtonFormField<T>(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      value: (value != null && items.contains(value)) ? value
      : null,
      items: items.map((item) {
        return DropdownMenuItem(value: item, child: Text(item.toString()));
      }).toList(),
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProfile,
            child: Text(
              'Save',
              style: TextStyle(
                color: _isSaving ? Colors.grey : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // --- BASIC ---
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Display Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _bioController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Bio',
                          hintText: 'Tell people about yourself...',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.edit),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Interested In',
                        value: _interestedIn,
                        items: _genderOptions,
                        onChanged: (val) => setState(() => _interestedIn = val),
                        hint: 'Select who you are interested in',
                      ),
                      const SizedBox(height: 16),

                      // --- ABOUT YOU ---
                      const Divider(),
                      const Text('About You', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      _buildDropdown<String>(
                        label: 'Occupation',
                        value: _occupation,
                        items: _occupations,
                        onChanged: (val) => setState(() => _occupation = val),
                        hint: 'Select your occupation',
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Education',
                        value: _education,
                        items: _educationLevels,
                        onChanged: (val) => setState(() => _education = val),
                        hint: 'Select your highest education',
                      ),
                      const SizedBox(height: 16),

                      // --- LIFESTYLE ---
                      const Divider(),
                      const Text('Lifestyle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      _buildDropdown<String>(
                        label: 'Drinking',
                        value: _drinking,
                        items: _drinkingOptions,
                        onChanged: (val) => setState(() => _drinking = val),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Smoking',
                        value: _smoking,
                        items: _smokingOptions,
                        onChanged: (val) => setState(() => _smoking = val),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Exercise',
                        value: _exercise,
                        items: _exerciseOptions,
                        onChanged: (val) => setState(() => _exercise = val),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Pets',
                        value: _pets,
                        items: _petOptions,
                        onChanged: (val) => setState(() => _pets = val),
                      ),
                      const SizedBox(height: 16),

                      // --- PERSONALITY ---
                      const Divider(),
                      const Text('Personality', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      _buildDropdown<String>(
                        label: 'Communication Style',
                        value: _communicationStyle,
                        items: _communicationStyles,
                        onChanged: (val) => setState(() => _communicationStyle = val),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Love Language',
                        value: _loveLanguage,
                        items: _loveLanguages,
                        onChanged: (val) => setState(() => _loveLanguage = val),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Personality Type',
                        value: _personalityType,
                        items: _personalityTypes,
                        onChanged: (val) => setState(() => _personalityType = val),
                      ),
                      const SizedBox(height: 16),

                      // --- FUN QUESTIONS ---
                      const Divider(),
                      const Text('Fun Questions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      _buildDropdown<String>(
                        label: 'Ideal First Date',
                        value: _idealFirstDate,
                        items: _firstDateOptions,
                        onChanged: (val) => setState(() => _idealFirstDate = val),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Weekend Activity',
                        value: _weekendActivity,
                        items: _weekendOptions,
                        onChanged: (val) => setState(() => _weekendActivity = val),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Zodiac Sign',
                        value: _zodiacSign,
                        items: _zodiacSigns,
                        onChanged: (val) => setState(() => _zodiacSign = val),
                      ),
                      const SizedBox(height: 16),

                      // --- PHOTOS ---
                      ProfilePhotoManager(
                        photos: _photos,
                        onPhotosChanged: (newPhotos) {
                          setState(() {
                            _photos = newPhotos;
                          });
                        },
                      ),
                      const SizedBox(height: 24),

                      // --- SAVE ---
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isSaving
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text(
                                  'Save Changes',
                                  style: TextStyle(color: Colors.white, fontSize: 18),
                                ),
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
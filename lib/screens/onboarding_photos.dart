import 'dart:convert';
import 'dart:async'; // For TimeoutException
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../config/api_config.dart';
import 'feed_screen.dart';

class OnboardingPhotos extends StatefulWidget {
  const OnboardingPhotos({super.key});

  @override
  State<OnboardingPhotos> createState() => _OnboardingPhotosState();
}

class _OnboardingPhotosState extends State<OnboardingPhotos> {
  final List<String> _photoUrls = [];
  bool _isUploading = false;
  bool _isSaving = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
  if (_photoUrls.length >= 6) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Maximum 6 photos allowed.')),
    );
    return;
  }

  final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
  if (pickedFile == null) return;

  setState(() => _isUploading = true);

  final token = await AuthService.getToken();
  if (token == null) {
    setState(() => _isUploading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please log in again')),
    );
    return;
  }

  final file = File(pickedFile.path);
  final bytes = await file.readAsBytes();

  var request = http.MultipartRequest(
    'POST',
    Uri.parse('${ApiConfig.baseUrl}/upload'),
  );
  request.headers['Authorization'] = 'Bearer $token';
  request.files.add(
    http.MultipartFile.fromBytes('photo', bytes, filename: pickedFile.name),
  );

  try {
    // ✅ TIMEOUT ADDED HERE
    var streamedResponse = await request.send().timeout(
      const Duration(seconds: 60),
      onTimeout: () {
        throw TimeoutException('Upload timed out');
      },
    );

    setState(() => _isUploading = false);

    if (streamedResponse.statusCode == 200) {
      final response = await http.Response.fromStream(streamedResponse);
      final data = jsonDecode(response.body);
      final photoUrl = data['photo'];
      setState(() {
        _photoUrls.add(photoUrl);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo uploaded!')),
      );
    } else {
      final response = await http.Response.fromStream(streamedResponse);
      final error = jsonDecode(response.body);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error['error'] ?? 'Upload failed'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    setState(() => _isUploading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Upload failed: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}

  Future<void> _removePhoto(int index) async {
    setState(() {
      _photoUrls.removeAt(index);
    });
  }

  Future<void> _saveAndContinue() async {
    if (_photoUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload at least 1 photo.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final userId = await AuthService.getUserId();
    final token = await AuthService.getToken();
    if (userId == null || token == null) {
      setState(() => _isSaving = false);
      return;
    }

    try {
      // Save the first photo as the main profile photo
      final mainPhoto = _photoUrls.first;

      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/users/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'photo': mainPhoto,
          'photos': _photoUrls,
        }),
      );

      setState(() => _isSaving = false);

      if (response.statusCode == 200) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const FeedScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save. Please try again.')),
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Network error. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Photos'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upload 2–6 photos',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload at least 1 photo to continue. ${_photoUrls.length}/6 uploaded',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _photoUrls.length + 1,
                itemBuilder: (context, index) {
                  if (index == _photoUrls.length) {
                    return GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: _isUploading
                            ? const Center(child: CircularProgressIndicator())
                            : const Center(
                                child: Icon(Icons.add, size: 40, color: Colors.grey),
                              ),
                      ),
                    );
                  }
                  return Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                            image: NetworkImage(_photoUrls[index]),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => _removePhoto(index),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveAndContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Complete Profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
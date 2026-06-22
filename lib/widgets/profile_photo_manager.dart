// lib/widgets/profile_photo_manager.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../services/auth_service.dart';

class ProfilePhotoManager extends StatefulWidget {
  final List<String> photos;
  final Function(List<String>) onPhotosChanged;
  final String? currentPhoto;

  const ProfilePhotoManager({
    super.key,
    required this.photos,
    required this.onPhotosChanged,
    this.currentPhoto,
  });

  @override
  State<ProfilePhotoManager> createState() => _ProfilePhotoManagerState();
}

class _ProfilePhotoManagerState extends State<ProfilePhotoManager> {
  List<String> _photos = [];
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _photos = List.from(widget.photos);
  }

  Future<void> _uploadPhoto() async {
    if (_photos.length >= 6) {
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
      var response = await request.send();
      if (response.statusCode == 200) {
        final data = jsonDecode(await response.stream.bytesToString());
        setState(() {
          _photos.add(data['photo']);
        });
        widget.onPhotosChanged(_photos);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo uploaded!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Upload failed. Please try again.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Network error. Please try again.')),
      );
    }

    setState(() => _isUploading = false);
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
    });
    widget.onPhotosChanged(_photos);
  }

  void _reorderPhotos(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = _photos.removeAt(oldIndex);
    setState(() {
      _photos.insert(newIndex, item);
    });
    widget.onPhotosChanged(_photos);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Photos',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Upload up to 6 photos. Drag to reorder. The first photo is your main profile picture.',
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
        const SizedBox(height: 16),
        _isUploading
            ? const Center(child: CircularProgressIndicator())
            : ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                onReorder: _reorderPhotos,
                children: [
                  ..._photos.asMap().entries.map((entry) {
                    final index = entry.key;
                    final url = entry.value;
                    return Card(
                      key: ValueKey(url),
                      child: ListTile(
                        leading: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            image: DecorationImage(
                              image: NetworkImage(url),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        title: Text('Photo ${index + 1}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () => _removePhoto(index),
                        ),
                      ),
                    );
                  }),
                  Card(
                    key: const ValueKey('add_button'),
                    child: ListTile(
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.add, color: Colors.grey),
                      ),
                      title: Text(
                        'Add Photo',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      onTap: _uploadPhoto,
                    ),
                  ),
                ],
              ),
      ],
    );
  }
}
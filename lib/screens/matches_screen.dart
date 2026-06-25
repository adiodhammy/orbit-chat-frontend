import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config/api_config.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  List<Map<String, dynamic>> _matches = [];
  Map<String, dynamic>? _ownStatus;
  List<Map<String, dynamic>> _othersStatus = [];
  bool _isLoading = true;
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchData();
    _listenToUpdates();
  }

  Future<void> _fetchData() async {
    await Future.wait([
      _fetchMatches(),
      _fetchStatuses(),
    ]);
  }

  Future<void> _fetchMatches() async {
    final token = await AuthService.getToken();
    if (token == null) return;

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/matches'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        _matches = List<Map<String, dynamic>>.from(data['matches']);
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchStatuses() async {
    final token = await AuthService.getToken();
    if (token == null) return;

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/status'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        _ownStatus = data['own'];
        _othersStatus = List<Map<String, dynamic>>.from(data['others']);
      });
    }
  }

  void _listenToUpdates() {
    // TODO: Listen to WebSocket events for new statuses / matches
    // For now, we'll refresh on tab change (already handled in MainScreen)
  }

  Future<void> _uploadStatus() async {
   final pickedFile = await _picker.pickImage(
  source: ImageSource.gallery,
);

if (pickedFile == null) return;

setState(() => _isUploading = true);

final token = await AuthService.getToken();
if (token == null) {
  setState(() => _isUploading = false);
  return;
}

final bytes = await pickedFile.readAsBytes();

var request = http.MultipartRequest(
  'POST',
  Uri.parse('${ApiConfig.baseUrl}/status'),
);


  
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      http.MultipartFile.fromBytes('image', bytes, filename: pickedFile.name),
    );

    try {
      print('STATUS UPLOAD START');
      var response = await request.send();
      print('STATUS RESPONSE: ${response.statusCode}');
      setState(() => _isUploading = false);
      if (response.statusCode == 201) {
        await _fetchStatuses();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status uploaded!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Upload failed')),
        );
      }
    } catch (e) {
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    }
  }

  void _viewStatus(Map<String, dynamic> status) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Stack(
            children: [
              Center(
                child: CachedNetworkImage(
                  imageUrl: status['imageUrl'],
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                  placeholder: (context, url) =>
                      const Center(child: CircularProgressIndicator()),
                  errorWidget: (context, url, error) =>
                      const Icon(Icons.broken_image, color: Colors.grey, size: 60),
                ),
              ),
              Positioned(
                top: 40,
                left: 16,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundImage: status['user']['photo'] != null
                          ? CachedNetworkImageProvider(status['user']['photo'])
                          : null,
                      child: status['user']['photo'] == null
                          ? Text(status['user']['name'][0].toUpperCase())
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      status['user']['name'],
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
              Positioned(
                top:20,
                right: 20,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white,
                  size: 30,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Matches'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // --- STATUS BAR ---
                Container(
                  height: 100,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      // Your own status (add / view)
                      GestureDetector(
                        onTap: _ownStatus != null
                            ? () => _viewStatus(_ownStatus!)
                            : _uploadStatus,
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                        radius: 30,
                                        backgroundColor: Colors.grey[300],
                                        backgroundImage: _ownStatus != null
                                            ? CachedNetworkImageProvider(
                                                _ownStatus!['imageUrl'],
                                              )
                                            : null,
                                        child: _isUploading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : (_ownStatus == null
                                                ? const Icon(
                                                    Icons.add,
                                                    color: Colors.grey,
                                                    size: 30,
                                                  )
                                                : null),
                                      ),
                                          
                                if (_ownStatus != null)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 16,
                                      height: 16,
                                      decoration: const BoxDecoration(
                                        color: Colors.blue,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 10,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _ownStatus != null ? 'My status' : 'Add status',
                              style: const TextStyle(fontSize: 11),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Other statuses
                      ..._othersStatus.map((status) {
                        return GestureDetector(
                          onTap: () => _viewStatus(status),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              children: [
                                Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 30,
                                      backgroundImage: status['user']['photo'] != null
                                          ? CachedNetworkImageProvider(status['user']['photo'])
                                          : null,
                                      child: status['user']['photo'] == null
                                          ? Text(status['user']['name'][0].toUpperCase())
                                          : null,
                                    ),
                                    // Colored ring (indicates status)
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 16,
                                        height: 16,
                                        decoration: const BoxDecoration(
                                          color: Colors.green,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 60,
                                  child: Text(
                                    status['user']['name'],
                                    style: const TextStyle(fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
                const Divider(height: 1),
                // --- MATCHES LIST ---
                Expanded(
                  child: _matches.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.favorite_border, size: 64, color: Colors.grey),
                              SizedBox(height: 16),
                              Text(
                                'No matches yet',
                                style: TextStyle(fontSize: 18),
                              ),
                              Text(
                                'Swipe right on someone to match!',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _matches.length,
                          itemBuilder: (context, index) {
                            final match = _matches[index];
                            final user = match['user'];
                            final matchId = match['matchId'];
                            final lastMessage = match['lastMessage'];
                            final hasStatus = _othersStatus.any((s) => s['userId'] == user['id']);

                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              child: ListTile(
                                leading: Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 28,
                                      backgroundImage: user['photo'] != null
                                          ? CachedNetworkImageProvider(user['photo'])
                                          : null,
                                      child: user['photo'] == null
                                          ? Text(user['name'][0].toUpperCase())
                                          : null,
                                    ),
                                    if (hasStatus)
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: Container(
                                          width: 14,
                                          height: 14,
                                          decoration: const BoxDecoration(
                                            color: Colors.green,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                title: Text(user['name']),
                                subtitle: Text(
                                  lastMessage != null
                                      ? lastMessage['content']
                                      : 'No messages yet',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: lastMessage != null
                                        ? Colors.black87
                                        : Colors.grey,
                                  ),
                                ),
                                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChatScreen(
                                        matchId: matchId,
                                        userId: user['id'],
                                        userName: user['name'],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
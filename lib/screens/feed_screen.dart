import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:confetti/confetti.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config/api_config.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';
import '../providers/theme_provider.dart';
import 'matches_screen.dart';
import 'settings_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<User> _users = [];
  bool _isLoading = true;
  int _currentIndex = 0;
  late ConfettiController _confettiController;
  int _currentPhotoIndex = 0;
  Map<String, int> _compatibilityScores = {};
  int _unreadCount = 0;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _fetchFeed();
    _listenToMessages();
    _getCurrentUser();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentUser() async {
    _currentUserId = await AuthService.getUserId();
  }

  void _listenToMessages() {
    ChatService.messages.listen((data) {
      if (data['type'] == 'new_message') {
        final message = data['message'];
        if (message['senderId'] != _currentUserId) {
          setState(() {
            _unreadCount++;
          });
          NotificationService().showMessageNotification(
            'New message',
            message['content'] ?? '[Image]',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MatchesScreen()),
              );
            },
          );
        }
      }
    }, onError: (error) {
      print('Message stream error: $error');
    });
  }

  Future<void> _fetchFeed() async {
    final token = await AuthService.getToken();
    if (token == null) return;

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/feed'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final users = (data['users'] as List)
          .map((u) => User.fromJson(u))
          .toList();
      setState(() {
        _users = users;
        _isLoading = false;
      });

      for (var user in users) {
        _fetchCompatibilityScore(user.id);
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchCompatibilityScore(String userId) async {
    final token = await AuthService.getToken();
    if (token == null) return;

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/compatibility/$userId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _compatibilityScores[userId] = data['compatibility'];
        });
      }
    } catch (e) {
      // ignore
    }
  }

  void _handleSwipe(String direction) async {
    if (_currentIndex >= _users.length) return;

    final user = _users[_currentIndex];
    final token = await AuthService.getToken();

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/swipe'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'swipedId': user.id,
        'direction': direction,
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      if (data['isMatch'] == true) {
        _confettiController.play();
        _showMatchDialog(user.name);
      }
      setState(() {
        _currentIndex++;
        _currentPhotoIndex = 0;
      });
    }
  }

  void _showMatchDialog(String name) {
    NotificationService().showMatchNotification(
      name,
       () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MatchesScreen()),
        );
      },
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('💖 It\'s a Match!'),
        content: Text('You matched with $name!'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MatchesScreen()),
              );
            },
            child: const Text('View Matches'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _confettiController.stop();
            },
            child: const Text('Keep Swiping'),
          ),
        ],
      ),
    );
  }

  void _showPhotoGallery(List<String> photos, int initialIndex) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: InteractiveViewer(
          panEnabled: true,
          boundaryMargin: const EdgeInsets.all(20),
          minScale: 0.5,
          maxScale: 4.0,
          child: CarouselSlider(
            options: CarouselOptions(
              height: MediaQuery.of(context).size.height,
              viewportFraction: 1.0,
              enableInfiniteScroll: false,
              initialPage: initialIndex,
            ),
            items: photos.map((url) {
              return Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: CachedNetworkImageProvider(url),
                    fit: BoxFit.contain,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ORBIT\'S CHAT'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => themeProvider.toggleTheme(),
          ),
          IconButton(
  icon: Stack(
    children: [
      const Icon(Icons.chat),
      if (_unreadCount > 0)
        Positioned(
          right: 0,
          top: 0,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$_unreadCount',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
    ],
  ),
  onPressed: () {
    setState(() => _unreadCount = 0);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MatchesScreen()),
    );
  },
),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to logout?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Logout', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await AuthService.logout();
                if (mounted) {
                  Navigator.pushReplacementNamed(context, '/');
                }
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _currentIndex >= _users.length
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 64, color: Colors.green),
                      SizedBox(height: 16),
                      Text(
                        'No more profiles to show!',
                        style: TextStyle(fontSize: 20),
                      ),
                      Text('Come back later for more matches'),
                    ],
                  ),
                )
              : Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        child: _buildSwipeCard(theme),
                      ),
                    ),
                    Align(
                      alignment: Alignment.topCenter,
                      child: ConfettiWidget(
                        confettiController: _confettiController,
                        blastDirectionality: BlastDirectionality.explosive,
                        shouldLoop: false,
                        colors: const [
                          Colors.red,
                          Colors.pink,
                          Colors.purple,
                          Colors.blue,
                          Colors.green,
                          Colors.yellow,
                          Colors.orange,
                          Colors.teal,
                          Colors.cyan,
                          Colors.lime,
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildSwipeCard(ThemeData theme) {
    final user = _users[_currentIndex];
    final photos = user.photos ?? [];
    final displayPhotos = photos.isNotEmpty ? photos : [user.photo ?? ''];
    final compatibility = _compatibilityScores[user.id];

    return GestureDetector(
      onPanUpdate: (details) {
        if (details.delta.dx > 80) {
          _handleSwipe('RIGHT');
        } else if (details.delta.dx < -80) {
          _handleSwipe('LEFT');
        }
      },
      child: Animate(
        effects: [
          FadeEffect(duration: 400.ms),
          ScaleEffect(duration: 400.ms),
        ],
        child: Container(
          width: double.infinity,
          height: 600,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // --- PHOTO CAROUSEL ---
              GestureDetector(
                onTap: () {
                  _showPhotoGallery(displayPhotos, _currentPhotoIndex);
                },
                child: CarouselSlider(
                  options: CarouselOptions(
                    height: 600,
                    viewportFraction: 1.0,
                    enableInfiniteScroll: false,
                    onPageChanged: (index, reason) {
                      setState(() => _currentPhotoIndex = index);
                    },
                  ),
                  items: displayPhotos.map((url) {
                    return Builder(
                      builder: (context) {
                        return Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            image: url.isNotEmpty
                                ? DecorationImage(
                                    image: CachedNetworkImageProvider(url),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: url.isEmpty
                              ? Center(
                                  child: Icon(Icons.person, size: 80, color: Colors.grey[400]),
                                )
                              : null,
                        );
                      },
                    );
                  }).toList(),
                ),
              ),

              // --- GRADIENT OVERLAY ---
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.3),
                      Colors.black.withOpacity(0.7),
                      Colors.black.withOpacity(0.85),
                    ],
                    stops: const [0.0, 0.3, 0.6, 1.0],
                  ),
                ),
              ),

              // --- USER INFO ---
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Compatibility Score
                      if (compatibility != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$compatibility% Match',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),

                      // Name + Verification
                      Row(
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (user.isEmailVerified == true || user.isPhoneVerified == true)
                            const Icon(
                              Icons.verified,
                              color: Colors.blue,
                              size: 24,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      if (user.occupation != null)
                        Text(
                          user.occupation!,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 18,
                          ),
                        ),
                      if (user.education != null)
                        Text(
                          user.education!,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      const SizedBox(height: 8),

                      if (user.bio != null && user.bio!.isNotEmpty)
                        Text(
                          user.bio!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      const SizedBox(height: 12),

                      // Interests
                      if (user.interests != null && user.interests!.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: user.interests!
                              .split(',')
                              .where((i) => i.trim().isNotEmpty)
                              .take(4)
                              .map((interest) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                interest.trim(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 20),

                      // Action Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          FloatingActionButton.small(
                            onPressed: () => _handleSwipe('LEFT'),
                            backgroundColor: Colors.red,
                            child: const Icon(Icons.close, color: Colors.white),
                          ),
                          FloatingActionButton(
                            onPressed: () => _handleSwipe('RIGHT'),
                            backgroundColor: Colors.green,
                            child: const Icon(Icons.favorite, color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Photo Indicator
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_currentPhotoIndex + 1}/${displayPhotos.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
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
import 'profile_screen.dart';
import 'discovery_settings_screen.dart';
import 'profile_details_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  // State
  List<User> _users = [];
  bool _isLoading = true;
  int _currentIndex = 0;
  late ConfettiController _confettiController;
  int _currentPhotoIndex = 0;
  Map<String, int> _compatibilityScores = {};
  int _unreadCount = 0;
  String? _currentUserId;
  int _selectedTab = 0; // 0: Discover, 1: Matches, 2: Profile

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
          setState(() => _unreadCount++);
          NotificationService().showMessageNotification(
            'New message',
            message['content'] ?? '[Image]',
            onTap: () {
              setState(() => _selectedTab = 1);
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
    if (token == null) {
      setState(() => _isLoading = false);
      if (mounted) Navigator.pushReplacementNamed(context, '/');
      return;
    }

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/feed'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final users = (data['users'] as List).map((u) => User.fromJson(u)).toList();
      setState(() {
        _users = users;
        _isLoading = false;
      });
      for (var user in users) _fetchCompatibilityScore(user.id);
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
        setState(() => _compatibilityScores[userId] = data['compatibility']);
      }
    } catch (_) {}
  }

  void _handleSwipe(String direction) async {
    if (_currentIndex >= _users.length) return;
    final user = _users[_currentIndex];
    final token = await AuthService.getToken();

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/swipe'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: jsonEncode({'swipedId': user.id, 'direction': direction}),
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
    NotificationService().showMatchNotification(name, () {
      setState(() => _selectedTab = 1);
    });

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
              setState(() => _selectedTab = 1);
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

  void _openDiscoverySettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DiscoverySettingsScreen()),
    );
  }

 Future<void> _openSearch() async {
  final selectedUser = await showSearch<User?>(
    context: context,
    delegate: _UserSearchDelegate(_users)
  );

  if (selectedUser != null && mounted) {
    _showUserProfile(selectedUser);
  }
}

void _showUserProfile(User user) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ProfileDetailsScreen(
        user: user,
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    // Tabs
    final List<Widget> _tabs = [
      // Discover
      _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _currentIndex >= _users.length
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 64, color: Colors.green),
                      SizedBox(height: 16),
                      Text('No more profiles to show!', style: TextStyle(fontSize: 20, color: Colors.white)),
                      Text('Come back later for more matches', style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                )
              : Stack(
                  children: [
                    // Full screen photo
                    Center(
                      child: SizedBox(
                        width: double.infinity,
                        height: size.height,
                        child: _buildSwipeCard(theme),
                      ),
                    ),
                    // Top overlay – ONLY gear, FOR YOU, search (no profile icon)
                    Positioned(
                      top: 48,
                      left: 16,
                      right: 16,
                      child: Row(
                        children: [
                          // Gear (Discovery Settings)
                          GestureDetector(
                            onTap: _openDiscoverySettings,
                            child: const CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.tune, color: Colors.white, size: 24),
                            ),
                          ),
                          const Spacer(),
                          // "FOR YOU" label
                          const Text(
                            'FOR YOU',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const Spacer(),
                          // Search icon
                          GestureDetector(
                            onTap: _openSearch,
                            child: const CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.search, color: Colors.white, size: 24),
                            ),
                          ),
                          const SizedBox(width: 8), // small spacing
                        ],
                      ),
                    ),
                    // Confetti
                    Align(
                      alignment: Alignment.topCenter,
                      child: ConfettiWidget(
                        confettiController: _confettiController,
                        blastDirectionality: BlastDirectionality.explosive,
                        shouldLoop: false,
                        colors: const [
                          Colors.red, Colors.pink, Colors.purple, Colors.blue,
                          Colors.green, Colors.yellow, Colors.orange, Colors.teal,
                          Colors.cyan, Colors.lime,
                        ],
                      ),
                    ),
                  ],
                ),
      // Matches
      const MatchesScreen(),
      // Profile
      const ProfileScreen(),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.black,
      body: IndexedStack(
        index: _selectedTab,
        children: _tabs,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (index) {
          setState(() => _selectedTab = index);
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.black.withOpacity(0.8),
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.explore),
            label: 'Discover',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Matches',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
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
    final size = MediaQuery.of(context).size;

    return GestureDetector(
      onPanUpdate: (details) {
        if (details.delta.dx > 80) _handleSwipe('RIGHT');
        else if (details.delta.dx < -80) _handleSwipe('LEFT');
      },
      child: Animate(
        effects: [FadeEffect(duration: 400.ms), ScaleEffect(duration: 400.ms)],
        child: Container(
          width: double.infinity,
          height: size.height,
          decoration: const BoxDecoration(color: Colors.black),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Photo carousel
              GestureDetector(
                onTap: () => _showPhotoGallery(displayPhotos, _currentPhotoIndex),
                child: CarouselSlider(
                  options: CarouselOptions(
                    height: size.height,
                    viewportFraction: 1.0,
                    enableInfiniteScroll: false,
                    onPageChanged: (index, reason) => setState(() => _currentPhotoIndex = index),
                  ),
                  items: displayPhotos.map((url) {
                    return Builder(
                      builder: (context) => Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          image: url.isNotEmpty
                              ? DecorationImage(
                                  image: CachedNetworkImageProvider(url),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: url.isEmpty
                            ? Center(child: Icon(Icons.person, size: 80, color: Colors.grey[400]))
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ),
              // Gradient overlay
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.5),
                      Colors.black.withOpacity(0.85),
                    ],
                    stops: const [0.0, 0.4, 0.7, 1.0],
                  ),
                ),
              ),
              // User info
              Positioned(
                bottom: 80,
                left: 20,
                right: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (compatibility != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$compatibility% Match',
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          user.name,
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        if (user.isEmailVerified == true || user.isPhoneVerified == true)
                          const Icon(Icons.verified, color: Colors.blue, size: 24),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (user.occupation != null)
                      Text(
                        user.occupation!,
                        style: const TextStyle(color: Colors.white70, fontSize: 18),
                      ),
                    if (user.education != null)
                      Text(
                        user.education!,
                        style: const TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                    const SizedBox(height: 8),
                    if (user.bio != null && user.bio!.isNotEmpty)
                      Text(
                        user.bio!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                      ),
                    const SizedBox(height: 12),
                    if (user.interests != null && user.interests!.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: user.interests!
                            .split(',')
                            .where((i) => i.trim().isNotEmpty)
                            .take(4)
                            .map((interest) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    interest.trim(),
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                  ),
                                ))
                            .toList(),
                      ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        FloatingActionButton.small(
                        heroTag: 'reject_btn',
                        onPressed: () => _handleSwipe('LEFT'),
                        backgroundColor: Colors.red,
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),

                      FloatingActionButton(
                        heroTag: 'like_btn',
                        onPressed: () => _handleSwipe('RIGHT'),
                        backgroundColor: Colors.green,
                        child: const Icon(
                          Icons.favorite,
                          color: Colors.white,
                        ),
                      ),
                        
                      ],
                    ),
                  ],
                ),
              ),
              // ✅ Photo indicator (stays)
              Positioned(
                top: 90,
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

// --- Search Delegate ---
class _UserSearchDelegate extends SearchDelegate<User?> {
  final List<User> _users;

  _UserSearchDelegate(this._users);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () => query = '',
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    final results = _users.where((user) =>
        user.name.toLowerCase().contains(query.toLowerCase())).toList();

    if (results.isEmpty) return const Center(child: Text('No users found'));

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final user = results[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: user.photo != null ? CachedNetworkImageProvider(user.photo!) : null,
            child: user.photo == null ? Text(user.name[0].toUpperCase()) : null,
          ),
          title: Text(user.name),
          subtitle: Text(user.bio ?? ''),
          onTap: () => close(context, user),
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) return const Center(child: Text('Search for users by name'));

    final results = _users.where((user) =>
        user.name.toLowerCase().contains(query.toLowerCase())).toList();

    if (results.isEmpty) return const Center(child: Text('No users found'));

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final user = results[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: user.photo != null ? CachedNetworkImageProvider(user.photo!) : null,
            child: user.photo == null ? Text(user.name[0].toUpperCase()) : null,
          ),
          title: Text(user.name),
          subtitle: Text(user.bio ?? ''),
          onTap: () => close(context, user),
        );
      },
    );
  }
}
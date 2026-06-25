import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/auth_service.dart';
import 'chat_screen.dart';
import '../models/user.dart';

class ProfileDetailsScreen extends StatefulWidget {
  final User user;

  const ProfileDetailsScreen({
    super.key,
    required this.user,
  });

  @override
  State<ProfileDetailsScreen> createState() =>
      _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState
    extends State<ProfileDetailsScreen> {

  int _currentPhoto = 0;

      int _calculateAge(DateTime? birthDate) {
      if (birthDate == null) return 0;

      final today = DateTime.now();

      int age = today.year - birthDate.year;

      if (today.month < birthDate.month ||
          (today.month == birthDate.month &&
              today.day < birthDate.day)) {
        age--;
      }

  return age;
}



  @override
  Widget build(BuildContext context) {

    final user = widget.user;

    final photos =
        user.photos != null && user.photos!.isNotEmpty
            ? user.photos!
            : [
                if (user.photo != null) user.photo!,
              ];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Text("Profile"),
        actions: [

          PopupMenuButton<String>(
            onSelected: (value) {

              if (value == "report") {

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Report feature coming soon"),
                  ),
                );

              }

              if (value == "block") {

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Block feature coming soon"),
                  ),
                );

              }

            },
            itemBuilder: (_) => const [

              PopupMenuItem(
                value: "report",
                child: Text("🚩 Report"),
              ),

              PopupMenuItem(
                value: "block",
                child: Text("🚫 Block"),
              ),

            ],
          ),

        ],
      ),

      body: SingleChildScrollView(

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            //--------------------------------------------------
            // PHOTO CAROUSEL
            //--------------------------------------------------

            CarouselSlider.builder(

              itemCount: photos.length,

              options: CarouselOptions(

                height: 430,

                viewportFraction: 1,

                enlargeCenterPage: false,

                onPageChanged: (index, reason) {

                  setState(() {

                    _currentPhoto = index;

                  });

                },

              ),

              itemBuilder: (context, index, realIndex) {

                return Stack(

                  fit: StackFit.expand,

                  children: [

                    CachedNetworkImage(

                      imageUrl: photos[index],

                      fit: BoxFit.cover,

                      errorWidget: (_, __, ___) => Container(
                        color: Colors.grey.shade300,
                        child: const Icon(
                          Icons.person,
                          size: 120,
                        ),
                      ),

                    ),

                    Positioned(

                      top: 18,

                      right: 18,

                      child: Container(

                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),

                        decoration: BoxDecoration(

                          color: Colors.black54,

                          borderRadius:
                              BorderRadius.circular(30),

                        ),

                        child: Text(

                          "${index + 1}/${photos.length}",

                          style: const TextStyle(

                            color: Colors.white,

                            fontWeight: FontWeight.bold,

                          ),

                        ),

                      ),

                    ),

                  ],

                );

              },

            ),

            const SizedBox(height: 16),

            Center(

              child: Row(

                mainAxisSize: MainAxisSize.min,

                children: List.generate(

                  photos.length,

                  (index) => AnimatedContainer(

                    duration:
                        const Duration(milliseconds: 300),

                    margin: const EdgeInsets.symmetric(
                      horizontal: 4,
                    ),

                    width: _currentPhoto == index ? 20 : 8,

                    height: 8,

                    decoration: BoxDecoration(

                      color: _currentPhoto == index
                          ? Colors.deepPurple
                          : Colors.grey,

                      borderRadius:
                          BorderRadius.circular(20),

                    ),

                  ),

                ),

              ),

            ),

            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Row(
                          children: [

                            Expanded(
                              child: Text(
                                "${user.name}, ${_calculateAge(user.birthDate)}",
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),

                            
                          ],
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [

                            const Icon(
                              Icons.circle,
                              color: Colors.green,
                              size: 12,
                            ),

                            const SizedBox(width: 6),

                            Text(
                              "Online",
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        if (user.bio != null &&
                            user.bio!.isNotEmpty)
                          Text(
                            user.bio!,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade800,
                              height: 1.4,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [

                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {

                        ScaffoldMessenger.of(context)
                            .showSnackBar(
                          const SnackBar(
                            content:
                                Text("Like feature coming soon"),
                          ),
                        );

                      },
                      icon: const Icon(Icons.favorite),
                      label: const Text("Like"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pink,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize:
                            const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final result = await AuthService.checkMatch(user.id);

                        if (!mounted) return;

                        if (result == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Unable to connect to server."),
                            ),
                          );
                          return;
                        }

                        if (result['matched'] == true) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                matchId: result['matchId'],
                                userId: user.id,
                                userName: user.name,
                              ),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "You need to match before you can chat.",
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.chat_bubble),
                      label: const Text("Chat"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),            
            //------------------------------------------------
            // INTERESTS
            //------------------------------------------------

            if (user.interests != null &&
                user.interests!.trim().isNotEmpty)

              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [

                        const Text(
                          "🏷 Interests",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 16),

                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: user.interests!
                              .split(",")
                              .map(
                                (interest) => Chip(
                                  backgroundColor:
                                      Colors.deepPurple.shade50,
                                  avatar: const Icon(
                                    Icons.favorite,
                                    color: Colors.deepPurple,
                                    size: 18,
                                  ),
                                  label: Text(
                                    interest.trim(),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 18),

            //------------------------------------------------
            // ABOUT
            //------------------------------------------------

            if (user.bio != null &&
                user.bio!.isNotEmpty)

              _buildCard(

                title: "📝 About",

                child: Text(

                  user.bio!,

                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                  ),

                ),

              ),

            //------------------------------------------------
            // RELATIONSHIP GOAL
            //------------------------------------------------

            if (user.relationshipGoal != null)

              _buildCard(

                title: "❤️ Looking For",

                child: Text(

                  user.relationshipGoal!,

                  style: const TextStyle(
                    fontSize: 16,
                  ),

                ),

              ),

            //------------------------------------------------
            // LIFESTYLE
            //------------------------------------------------

            _buildCard(

              title: "🌿 Lifestyle",

              child: Column(

                children: [

                  _buildInfoRow(
                    "🍷 Drinks",
                    user.drinking,
                  ),

                  _buildInfoRow(
                    "🚭 Smoking",
                    user.smoking,
                  ),

                  _buildInfoRow(
                    "💪 Exercise",
                    user.exercise,
                  ),

                  _buildInfoRow(
                    "🐶 Pets",
                    user.pets,
                  ),

                ],

              ),

            ),

            //------------------------------------------------
            // PERSONALITY
            //------------------------------------------------

            _buildCard(

              title: "😊 Personality",

              child: Column(

                children: [

                  _buildInfoRow(
                    "💬 Communication",
                    user.communicationStyle,
                  ),

                  _buildInfoRow(
                    "❤️ Love Language",
                    user.loveLanguage,
                  ),

                  _buildInfoRow(
                    "✨ Personality",
                    user.personalityType,
                  ),

                ],

              ),

            ),          
            //------------------------------------------------
            // CAREER & EDUCATION
            //------------------------------------------------

            _buildCard(
              title: "🎓 Career & Education",
              child: Column(
                children: [

                  _buildInfoRow(
                    "💼 Occupation",
                    user.occupation,
                  ),

                  _buildInfoRow(
                    "🏫 School",
                    user.school,
                  ),

                  _buildInfoRow(
                    "📚 Education",
                    user.education,
                  ),

                ],
              ),
            ),

            //------------------------------------------------
            // FUN FACTS
            //------------------------------------------------

            _buildCard(
              title: "🎉 Fun Facts",
              child: Column(
                children: [

                  _buildInfoRow(
                    "☕ Ideal First Date",
                    user.idealFirstDate,
                  ),

                  _buildInfoRow(
                    "🌴 Weekend",
                    user.weekendActivity,
                  ),

                  _buildInfoRow(
                    "♈ Zodiac",
                    user.zodiacSign,
                  ),

                ],
              ),
            ),

            const SizedBox(height: 25),

            

          

            

          

          ],
        ),
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 18),

              child,

            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    String title,
    String? value,
  ) {

    if (value == null || value.isEmpty) {
      return const SizedBox();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          SizedBox(
            width: 150,
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          Expanded(
            child: Text(value),
          ),

        ],
      ),
    );
  }
}              
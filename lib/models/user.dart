class User {
  final String id;
  final String name;
  final String? phoneOrEmail;
  final String? bio;
  final String? photo;
  final String? interests;
  final DateTime? birthDate;
  final String? gender;
  final bool isVerified;

  // --- Basic ---
  final String? interestedIn;

  // --- About You ---
  final String? occupation;
  final String? school;
  final String? education;

  // --- Relationship Goals ---
  final String? relationshipGoal; // already present, but keep

  // --- Lifestyle ---
  final String? drinking;
  final String? smoking;
  final String? exercise;
  final String? pets;

  // --- Personality ---
  final String? communicationStyle;
  final String? loveLanguage;
  final String? personalityType;

  // --- Fun Questions ---
  final String? idealFirstDate;
  final String? weekendActivity;
  final String? zodiacSign;

  // --- Verification & Photos ---
  final bool? isEmailVerified;
  final bool? isPhoneVerified;
  final List<String>? photos;

  // --- Other existing fields (optional extras) ---
  final int? height;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final String? verificationToken;
  final DateTime? verifiedAt;
  final String? resetToken;
  final DateTime? resetTokenExpiry;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isPremium;

  User({
    required this.id,
    required this.name,
    this.phoneOrEmail,
    this.bio,
    this.photo,
    this.interests,
    this.birthDate,
    this.gender,
    this.isVerified = false,
    this.isPremium = false,
    // New fields
    this.interestedIn,
    this.occupation,
    this.school,
    this.education,
    this.relationshipGoal,
    this.drinking,
    this.smoking,
    this.exercise,
    this.pets,
    this.communicationStyle,
    this.loveLanguage,
    this.personalityType,
    this.idealFirstDate,
    this.weekendActivity,
    this.zodiacSign,
    this.isEmailVerified,
    this.isPhoneVerified,
    this.photos,
    // Optional extras
    this.height,
    this.phone,
    this.latitude,
    this.longitude,
    this.verificationToken,
    this.verifiedAt,
    this.resetToken,
    this.resetTokenExpiry,
    this.createdAt,
    this.updatedAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      phoneOrEmail: json['phoneOrEmail'],
      bio: json['bio'],
      photo: json['photo'],
      interests: json['interests'],
      birthDate: json['birthDate'] != null
          ? DateTime.parse(json['birthDate'])
          : null,
      gender: json['gender'],
      isVerified: json['isVerified'] ?? false,
      isPremium: json['isPremium'] ?? false,
      // New fields
      interestedIn: json['interestedIn'],
      occupation: json['occupation'],
      school: json['school'],
      education: json['education'],
      relationshipGoal: json['relationshipGoal'],
      drinking: json['drinking'],
      smoking: json['smoking'],
      exercise: json['exercise'],
      pets: json['pets'],
      communicationStyle: json['communicationStyle'],
      loveLanguage: json['loveLanguage'],
      personalityType: json['personalityType'],
      idealFirstDate: json['idealFirstDate'],
      weekendActivity: json['weekendActivity'],
      zodiacSign: json['zodiacSign'],
      isEmailVerified: json['isEmailVerified'],
      isPhoneVerified: json['isPhoneVerified'],
      photos: json['photos'] != null ? List<String>.from(json['photos']) : null,
      // Optional extras
      height: json['height'],
      phone: json['phone'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      verificationToken: json['verificationToken'],
      verifiedAt: json['verifiedAt'] != null
          ? DateTime.parse(json['verifiedAt'])
          : null,
      resetToken: json['resetToken'],
      resetTokenExpiry: json['resetTokenExpiry'] != null
          ? DateTime.parse(json['resetTokenExpiry'])
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
    );
  }
}
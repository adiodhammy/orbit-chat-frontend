import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/user.dart';

class AuthService {
  static const String tokenKey = 'jwt_token';
  static const String userIdKey = 'user_id';
  static const String _onboardingKey = 'onboarding_completed';

  // --- REGISTER ---
  static Future<Map<String, dynamic>> register({
    required String phoneOrEmail,
    required String password,
    required String name,
    required String birthDate,
    required String gender,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phoneOrEmail': phoneOrEmail,
          'password': password,
          'name': name,
          'birthDate': birthDate,
          'gender': gender,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        await _saveToken(data['token'], data['user']['id']);
        return {'success': true, 'user': User.fromJson(data['user'])};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['error'] ?? 'Registration failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error. Please try again.'};
    }
  }

  // --- LOGIN ---
  static Future<Map<String, dynamic>> login({
    required String phoneOrEmail,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phoneOrEmail': phoneOrEmail,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _saveToken(data['token'], data['user']['id']);
        return {'success': true, 'user': User.fromJson(data['user'])};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['error'] ?? 'Login failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error. Please try again.'};
    }
  }

  // --- VERIFY EMAIL ---
  static Future<Map<String, dynamic>> verifyEmail(String token) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/auth/verify?token=$token'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data['message']};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['error'] ?? 'Verification failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error. Please try again.'};
    }
  }

  // --- REQUEST PASSWORD RESET ---
  static Future<Map<String, dynamic>> requestPasswordReset(String email) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/request-reset'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data['message']};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['error'] ?? 'Request failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error. Please try again.'};
    }
  }

  // --- RESET PASSWORD ---
  static Future<Map<String, dynamic>> resetPassword(String token, String newPassword) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'token': token,
          'newPassword': newPassword,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data['message']};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['error'] ?? 'Reset failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error. Please try again.'};
    }
  }

  // --- MARK MESSAGES AS READ ---
  static Future<void> markMessagesAsRead(String matchId) async {
    final token = await getToken();
    if (token == null) return;
    try {
      await http.put(
        Uri.parse('${ApiConfig.baseUrl}/messages/read/$matchId'),
        headers: {'Authorization': 'Bearer $token'},
      );
    } catch (e) {
      print('Error marking messages as read: $e');
    }
  }

  // --- GET USER PROFILE ---
  static Future<User?> getUserProfile(String userId) async {
    final token = await getToken();
    if (token == null) return null;
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/users/$userId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return User.fromJson(data['user']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // --- UPDATE USER PROFILE ---
  static Future<bool> updateUserProfile(String userId, Map<String, dynamic> data) async {
    final token = await getToken();
    if (token == null) return false;
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/users/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // --- GET PREFERENCES ---
  static Future<Map<String, dynamic>?> getPreferences() async {
    final token = await getToken();
    if (token == null) return null;
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/preferences'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['preference'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // --- SAVE PREFERENCES ---
  static Future<bool> savePreferences({
    required int minAge,
    required int maxAge,
    required int maxDistance,
    required String preferredGender,
  }) async {
    final token = await getToken();
    if (token == null) return false;
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/preferences'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'minAge': minAge,
          'maxAge': maxAge,
          'maxDistance': maxDistance,
          'preferredGender': preferredGender,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // --- UPLOAD CHAT IMAGE ---
  static Future<String?> uploadChatImage(File imageFile) async {
    final token = await getToken();
    if (token == null) return null;

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/upload/chat'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );

      var response = await request.send();
      if (response.statusCode == 200) {
        final data = jsonDecode(await response.stream.bytesToString());
        return data['imageUrl'];
      }
      return null;
    } catch (e) {
      print('Error uploading chat image: $e');
      return null;
    }
  }

  // --- UPLOAD CHAT AUDIO ---
  static Future<String?> uploadChatAudio(File audioFile) async {
    final token = await getToken();
    if (token == null) return null;

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/upload/chat/audio'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        await http.MultipartFile.fromPath('audio', audioFile.path),
      );

      var response = await request.send();
      if (response.statusCode == 200) {
        final data = jsonDecode(await response.stream.bytesToString());
        return data['audioUrl'];
      }
      return null;
    } catch (e) {
      print('Error uploading chat audio: $e');
      return null;
    }
  }

  // --- CHECK ONBOARDING COMPLETION ---
  static Future<bool> hasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final flag = prefs.getBool(_onboardingKey) ?? false;
    if (!flag) return false;

    final userId = await getUserId();
    if (userId == null) return false;
    final user = await getUserProfile(userId);
    if (user == null) return false;

    final hasPhoto = user.photo != null && user.photo!.isNotEmpty;
    final hasBio = user.bio != null && user.bio!.isNotEmpty;
    final interests = user.interests?.split(',').where((i) => i.trim().isNotEmpty).toList() ?? [];
    final hasEnoughInterests = interests.length >= 3;

    final preferences = await getPreferences();
    return hasPhoto && hasBio && hasEnoughInterests && preferences != null;
  }

  // --- MARK ONBOARDING COMPLETE ---
  static Future<void> markOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }

  // --- SAVE TOKEN ---
  static Future<void> _saveToken(String token, String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tokenKey, token);
    await prefs.setString(userIdKey, userId);
  }

  // --- GET TOKEN ---
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(tokenKey);
  }

  // --- GET USER ID ---
  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(userIdKey);
  }

  // --- CHECK MATCH WITH USER ---
static Future<Map<String, dynamic>?> checkMatch(String otherUserId) async {
  final token = await getToken();

  print("TOKEN: $token");
  print("USER ID: $otherUserId");

  if (token == null) return null;

  try {
    final url = '${ApiConfig.baseUrl}/matches/with/$otherUserId';

    print("GET $url");

    final response = await http.get(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    print("STATUS: ${response.statusCode}");
    print("BODY: ${response.body}");

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    return null;
  } catch (e) {
    print("CHECK MATCH ERROR: $e");
    return null;
  }
}

  // --- LOGOUT ---
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
    await prefs.remove(userIdKey);
  }
}
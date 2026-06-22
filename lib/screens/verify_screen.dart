import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class VerifyScreen extends StatefulWidget {
  final String token;
  const VerifyScreen({super.key, required this.token});

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  bool _isLoading = true;
  String _message = '';
  bool _success = false;

  @override
  void initState() {
    super.initState();
    _verify();
  }

  Future<void> _verify() async {
    final result = await AuthService.verifyEmail(widget.token);
    setState(() {
      _isLoading = false;
      _success = result['success'] == true;
      _message = result['success'] ? result['message'] : result['error'] ?? 'Verification failed';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _isLoading
                  ? const CircularProgressIndicator()
                  : Icon(
                      _success ? Icons.check_circle : Icons.error,
                      size: 80,
                      color: _success ? Colors.green : Colors.red,
                    ),
              const SizedBox(height: 16),
              Text(
                _isLoading ? 'Verifying...' : _message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 24),
              if (!_isLoading)
                ElevatedButton(
                  onPressed: () => Navigator.pushReplacementNamed(context, '/'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Go to Login'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
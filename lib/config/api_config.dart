class ApiConfig {
  // --- Production (Render) ---
  static const String baseUrl = 'https://orbit-chat-backend-1.onrender.com';
  static const String wsUrl = 'wss://orbit-chat-backend-1.onrender.com';
  
  // --- Local Development (uncomment when testing locally) ---
  // static const String baseUrl = 'http://localhost:4000';
  // static const String wsUrl = 'ws://localhost:4000';
  
  // --- Android Emulator (uncomment when testing on emulator) ---
  // static const String baseUrl = 'http://10.0.2.2:4000';
  // static const String wsUrl = 'ws://10.0.2.2:4000';
}
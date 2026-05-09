import 'package:dio/dio.dart';

class ApiService {
  // If using emulator: 'http://10.0.2.2:8000'
  // If using physical device + adb reverse: 'http://127.0.0.1:8000'
  static const String baseUrl = 'http://127.0.0.1:8000'; 
  
  final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    // [OPTIMIZATION] Short timeout for snappy connection detection
    connectTimeout: const Duration(seconds: 2), 
    receiveTimeout: const Duration(seconds: 2),
  ));

  // --- SYSTEM HEALTH & CONTROL ---

  Future<bool> checkHealth() async {
    try {
      // We use a lighter request just to check the pulse
      final response = await _dio.get('/health');
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getStatus() async {
    final response = await _dio.get('/status');
    return response.data;
  }

  Future<void> stopAgent() async {
    await _dio.post('/stop');
  }

  Future<void> fixKeyboard() async {
    await _dio.post('/fix_keyboard');
  }

  // --- EXECUTION ---

 Future<void> sendCommand(String task, {String? appCard, bool reasoning = false}) async {
    await _dio.post('/execute', data: {
      'command': task,
      'app_card': appCard,
      'reasoning': reasoning // [NEW]
    });
  }

  // --- MACROS (Prompts Only) ---

  Future<List<Map<String, dynamic>>> getMacros() async {
    try {
      final response = await _dio.get('/macros');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      return [];
    }
  }

  // [UPDATED] Removed 'appCard' argument here to enforce separation 
  // consistent with your new UI logic.
  Future<void> saveMacro(String name, String template) async {
    await _dio.post('/macros', data: {
      'name': name,
      'template': template,
    });
  }

  // --- APP GUIDES (Context/Navigation Only) ---

  Future<List<Map<String, dynamic>>> getAppGuides() async {
    try {
      final response = await _dio.get('/app_guides'); 
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      return [];
    }
  }

  Future<void> saveAppGuide(String appName, String title, String content) async {
    await _dio.post('/app_guides', data: {
      'app_name': appName,
      'title': title,
      'content': content, 
    });
  }


Future<List<String>> getHistory() async {
    try {
      final response = await _dio.get('/history');
      return List<String>.from(response.data);
    } catch (e) {
      return [];
    }
  }

}
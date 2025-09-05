import 'package:dio/dio.dart';

class AppConnection {
  final dio = Dio();
  Future<void> toggle() async {
    try {
      final response = await dio.get('http://esp8266-01.local/toggle');
      print('پاسخ دریافتی: ${response}');
    } catch (e) {
      print('خطا در دریافت پاسخ: $e');
    }
  }
}

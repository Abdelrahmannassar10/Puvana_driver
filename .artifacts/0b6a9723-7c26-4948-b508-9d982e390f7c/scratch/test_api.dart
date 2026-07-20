import 'dart:io';
import 'package:http/http.dart' as http;

void main() async {
  final baseUrl = 'https://puvana.onrender.com';
  print('Testing connection to $baseUrl...');
  
  try {
    final response = await http.get(Uri.parse(baseUrl)).timeout(const Duration(seconds: 45));
    print('Status Code: ${response.statusCode}');
    if (response.statusCode < 500) {
      print('API is reachable!');
    } else {
      print('Server error on $baseUrl');
    }
  } catch (e) {
    print('Failed to reach API: $e');
  }
}

import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/constants.dart';
import '../models/user.dart';

class ApiService {
  final String _baseUrl = AppConstants.baseUrl;

  Future<Map<String, dynamic>> register(
    String username,
    String email,
    String password,
    String fullName,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'username': username,
        'email': email,
        'password': password,
        'nama_lengkap': fullName,
      }),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body);
    } else {
      try {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Registration failed');
      } catch (e) {
        throw Exception(
          'Failed to register with status code: ${response.statusCode}',
        );
      }
    }
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'username': username, 'password': password}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body);
    } else {
      try {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Login failed');
      } catch (e) {
        throw Exception(
          'Failed to login with status code: ${response.statusCode}',
        );
      }
    }
  }

  Future<Map<String, dynamic>> predict(XFile imageFile, String token) async {
    final uri = Uri.parse('$_baseUrl/predict');
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = 'Bearer $token';

    final mimeType =
        imageFile.path.endsWith('.png')
            ? MediaType('image', 'png')
            : MediaType('image', 'jpeg');

    if (kIsWeb) {
      final bytes = await imageFile.readAsBytes();
      final filename =
          imageFile.name.isEmpty ? 'uploaded_image.jpg' : imageFile.name;

      final multipartFile = http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: filename,
        contentType: mimeType,
      );
      request.files.add(multipartFile);
    } else {
      final multipartFile = await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: mimeType,
      );
      request.files.add(multipartFile);
    }

    final response = await request.send();
    final responseData = await http.Response.fromStream(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(responseData.body);
    } else {
      try {
        final error = json.decode(responseData.body);
        throw Exception(error['error'] ?? 'Gagal melakukan prediksi');
      } catch (e) {
        throw Exception(
          'Gagal melakukan prediksi dengan status code: ${response.statusCode}',
        );
      }
    }
  }

  Future<List<dynamic>> getUserHistory(String token) async {
    final url = Uri.parse('$_baseUrl/riwayat');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(response.body);
      } else {
        throw Exception(
          'Gagal memuat riwayat. Status Code: ${response.statusCode}. Pesan: ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Tidak dapat terhubung ke server: ${e.toString()}');
    }
  }

  Future<List<dynamic>> getAllHistory(String token) async {
    final url = Uri.parse('$_baseUrl/riwayat/all');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(response.body);
      } else {
        throw Exception(
          'Gagal memuat semua riwayat. Status Code: ${response.statusCode}. Pesan: ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Tidak dapat terhubung ke server: ${e.toString()}');
    }
  }

  Future<List<User>> getAllUsers(String token) async {
    final url = Uri.parse('$_baseUrl/users');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        List<dynamic> usersJson = json.decode(response.body);
        return usersJson.map((json) => User.fromJson(json)).toList();
      } else if (response.statusCode == 401) {
        throw Exception('Unauthorized. Token expired or invalid.');
      } else {
        String errorMessage =
            'Failed to load users. Status Code: ${response.statusCode}.';
        try {
          final errorBody = json.decode(response.body);
          errorMessage +=
              ' Message: ${errorBody['message'] ?? errorBody['error'] ?? 'Unknown error'}.';
        } catch (_) {
          errorMessage += ' Raw response: ${response.body}.';
        }
        throw Exception(errorMessage);
      }
    } catch (e) {
      throw Exception('Could not connect to the server: ${e.toString()}');
    }
  }
}

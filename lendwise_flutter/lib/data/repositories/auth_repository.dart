import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/api_constants.dart';
import '../models/user_model.dart';
import '../providers/dio_provider.dart';

const _storage = FlutterSecureStorage();

class AuthRepository {
  final Dio _dio;

  AuthRepository(this._dio);

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    debugPrint('LOGIN STARTED');
    debugPrint('EMAIL: $email');

    try {
      final response = await _dio.post(
        ApiConstants.login,
        data: {
          'email': email,
          'password': password,
        },
      );

      debugPrint('LOGIN STATUS: ${response.statusCode}');
      debugPrint('LOGIN RESPONSE: ${response.data}');

      final token = response.data['token'] as String;
      final user = UserModel.fromJson(response.data['user']);

      await _storage.write(
        key: 'auth_token',
        value: token,
      );

      debugPrint('TOKEN SAVED');

      return {
        'token': token,
        'user': user,
      };
    } on DioException catch (e) {
      debugPrint('LOGIN DIO ERROR: ${e.message}');
      debugPrint('STATUS CODE: ${e.response?.statusCode}');
      debugPrint('ERROR RESPONSE: ${e.response?.data}');
      rethrow;
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');
      rethrow;
    }
  }

  Future<UserModel> me() async {
    final response = await _dio.get(ApiConstants.me);
    return UserModel.fromJson(response.data['user']);
  }

  Future<void> logout() async {
    try {
      await _dio.post(ApiConstants.logout);
    } finally {
      await _storage.delete(key: 'auth_token');
    }
  }

  Future<String?> getToken() => _storage.read(key: 'auth_token');

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: 'auth_token');
    return token != null;
  }
}
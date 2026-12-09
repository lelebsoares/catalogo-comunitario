
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

enum AuthStatus {
  checking,
  authenticated,
  unauthenticated,
}

class AuthProvider extends ChangeNotifier {
  final AuthRepository repository;

  AuthProvider({required this.repository});

  AuthStatus _status = AuthStatus.checking;
  UserModel? _user;
  String? _errorMessage;
  bool _isLoading = false;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  Future<void> checkAuthStatus() async {
    _status = AuthStatus.checking;
    notifyListeners();

    try {
      final hasSession = await repository.hasSession();

      _status = hasSession
          ? AuthStatus.authenticated
          : AuthStatus.unauthenticated;
    } catch (_) {
      _status = AuthStatus.unauthenticated;
    }

    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await repository.login(
        email: email,
        password: password,
      );

      _status = AuthStatus.authenticated;
      return true;
    } catch (e) {
      _errorMessage = _getErrorMessage(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await repository.register(
        name: name,
        email: email,
        password: password,
      );

      _status = AuthStatus.authenticated;
      return true;
    } catch (e) {
      _errorMessage = _getErrorMessage(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await repository.logout();

    _user = null;
    _errorMessage = null;
    _status = AuthStatus.unauthenticated;

    notifyListeners();
  }

  Future<void> handleUnauthorized() async {
    await logout();
  }

  String _getErrorMessage(dynamic error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map) {
        if (data['error'] != null) {
          return data['error'].toString();
        }

        if (data['detail'] is List &&
            (data['detail'] as List).isNotEmpty) {
          final firstError = (data['detail'] as List).first;

          if (firstError is Map && firstError['msg'] != null) {
            return firstError['msg'].toString();
          }
        }
      }

      if (error.response?.statusCode == 409) {
        return 'Este e-mail já está cadastrado.';
      }

      if (error.response?.statusCode == 400) {
        return 'Os dados informados são inválidos.';
      }

      if (error.response?.statusCode == 422) {
        return 'Confira os campos preenchidos.';
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Não foi possível conectar ao servidor. Verifique sua conexão.';
      }

      if (error.response != null) {
        return 'Erro no servidor (${error.response?.statusCode}).';
      }

      return 'Falha na comunicação com a API: ${error.message ?? "erro desconhecido"}.';
    }

    return 'Ocorreu um erro inesperado: $error';
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

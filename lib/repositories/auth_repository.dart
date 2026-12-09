
import '../core/constants/api_constants.dart';
import '../core/services/api_service.dart';
import '../core/services/storage_service.dart';
import '../models/user_model.dart';

class AuthRepository {
  final ApiService apiService;
  final StorageService storageService;

  AuthRepository({
    required this.apiService,
    required this.storageService,
  });

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final response = await apiService.post(
      ApiConstants.login,
      data: {
        'email': email,
        'password': password,
      },
    );

    return _processAuthResponse(response.data);
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await apiService.post(
      ApiConstants.register,
      data: {
        'name': name,
        'email': email,
        'password': password,
      },
    );

    return _processAuthResponse(response.data);
  }

  Future<UserModel> _processAuthResponse(dynamic responseData) async {
    final data = Map<String, dynamic>.from(responseData);

    final token = data['token'] as String;

    await storageService.saveToken(token);

    return UserModel.fromJson(
      Map<String, dynamic>.from(data['user']),
    );
  }

  Future<void> logout() async {
    await storageService.deleteToken();
  }

  Future<bool> hasSession() async {
    return await storageService.hasToken();
  }
}

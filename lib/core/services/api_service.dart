import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../../config/app_config.dart';

/// Единая точка обращения к серверу.
///
/// Токен хранится в памяти и читается из хранилища один раз, а не перед
/// каждым запросом. Запросы и ответы не печатаются: раньше в системный
/// журнал попадали пароль при входе и токен авторизации.
class ApiService {
  late final Dio _dio;
  static final ApiService _instance = ApiService._internal();

  String? _token;
  bool _tokenLoaded = false;

  factory ApiService() => _instance;

  ApiService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _readToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401) {
          // Токен отозван или истёк: при следующем запросе перечитаем хранилище
          _tokenLoaded = false;
          _token = null;
        }
        return handler.next(error);
      },
    ));
  }

  Future<String?> _readToken() async {
    if (!_tokenLoaded) {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(AppConstants.tokenKey);
      // Пустой результат не запоминаем: токен появится сразу после входа
      _tokenLoaded = _token != null;
    }
    return _token;
  }

  /// Сбросить токен из памяти (вызывается при входе и выходе).
  void resetToken() {
    _token = null;
    _tokenLoaded = false;
  }

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) {
    return _dio.get(path, queryParameters: queryParameters);
  }

  Future<Response> post(String path, {dynamic data}) {
    return _dio.post(path, data: data);
  }

  Future<Response> patch(String path, {dynamic data}) {
    return _dio.patch(path, data: data);
  }

  Future<Response> delete(String path) {
    return _dio.delete(path);
  }
}
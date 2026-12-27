import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

typedef Json = Map<String, dynamic>;

class ClinicApi {
  static String get baseUrl {
    const override = String.fromEnvironment('API_URL');
    if (override.isNotEmpty) return override;
    if (kIsWeb) return '${Uri.base.origin}/api/v1/';
    final host = defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
    return 'http://$host:8000/api/v1/';
  }

  final Dio _client = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      headers: {'Accept': 'application/json'},
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
    ),
  );

  String? name;
  String? phone;
  bool get signedIn => name != null;
  VoidCallback? onExpired;

  ClinicApi() {
    _client.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) {
          if (error.response?.statusCode == 401 && signedIn) {
            _clear();
            onExpired?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  Future<Json> requestOtp(String number) async {
    final response = await _client.post<Json>(
      'auth/otp/request',
      data: {'phone': number},
    );
    return response.data!;
  }

  Future<void> verify(String number, String code) async {
    final response = await _client.post<Json>(
      'auth/otp/verify',
      data: {'phone': number, 'code': code},
    );
    final data = response.data!;
    _client.options.headers['Authorization'] = 'Bearer ${data['token']}';
    final user = data['data'] as Json;
    phone = user['phone'] as String;
    name = user['name'] as String;
  }

  Future<void> updateName(String value) async {
    final result = await _client.patch<Json>('me', data: {'name': value});
    name = (result.data!['data'] as Json)['name'] as String;
  }

  void _clear() {
    _client.options.headers.remove('Authorization');
    name = null;
    phone = null;
  }

  Future<void> logout() async {
    await _client.post<void>('auth/logout');
    _clear();
  }

  Future<List<Json>> _list(String path, [Json? query]) async {
    final response = await _client.get<Json>(path, queryParameters: query);
    return (response.data!['data'] as List<dynamic>).cast<Json>();
  }

  Future<List<Json>> search(String text) => _list('offerings', {'q': text});
  Future<List<Json>> availability(int id) =>
      _list('offerings/$id/availability');
  Future<List<Json>> appointments() => _list('appointments');

  Future<Json> book(int window, String key) async {
    final response = await _client.post<Json>(
      'appointments',
      data: {'window_id': window},
      options: Options(headers: {'Idempotency-Key': key}),
    );
    return response.data!['data'] as Json;
  }

  Future<void> cancel(int id) async {
    await _client.post<Json>('appointments/$id/cancel');
  }

  void dispose() => _client.close();
}

String apiMessage(Object error) {
  if (error is! DioException) return 'تعذر إكمال العملية. أعد المحاولة.';
  final data = error.response?.data;
  final message = data is Json ? data['message']?.toString() : null;
  return switch (error.response?.statusCode) {
    401 => 'انتهت الجلسة، سجّل الدخول من جديد.',
    409 => message ?? 'تغيّر التوفر. حدّث القائمة.',
    422 =>
      message != null && RegExp('[ء-ي]').hasMatch(message)
          ? message
          : 'تحقق من البيانات المدخلة.',
    429 => 'انتظر قليلًا قبل المحاولة مرة أخرى.',
    503 => 'قناة الدخول التجريبية غير متاحة.',
    null => 'تعذّر الاتصال بالخادم. تحقق من تشغيله ثم أعد المحاولة.',
    _ => 'تعذر إكمال الطلب. أعد المحاولة.',
  };
}

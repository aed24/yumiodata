import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, dynamic>;

/// Override with --dart-define=API_URL=http://192.168.1.20:8000 to use a real phone.
final String apiUrl = () {
  const given = String.fromEnvironment('API_URL');
  if (given.isNotEmpty) return given;
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  return android ? 'http://10.0.2.2:8000' : 'http://127.0.0.1:8000';
}();

class ApiException implements Exception {
  ApiException(this.message, [this.status = 0, this.rule]);
  final String message;
  final int status;
  final String? rule;
  @override
  String toString() => message;
}

/// The signed-in user, their addresses and the cart badge.
class Session extends ChangeNotifier {
  String? token;
  Json? user;
  List<Json> addresses = [];
  int? addressId;
  int cartCount = 0;
  late SharedPreferences _prefs;

  String get role => user?['role'] ?? '';
  Json? get address => addresses.where((a) => a['address_id'] == addressId).firstOrNull;
  String get addressQuery => addressId == null ? '' : 'address_id=$addressId';

  Future<void> restore() async {
    _prefs = await SharedPreferences.getInstance();
    token = _prefs.getString('token');
    addressId = _prefs.getInt('address_id');
    if (token == null) return;
    try {
      user = await api.get('/me') as Json;
      await refresh();
    } on ApiException catch (e) {
      if (e.status == 401) await signOut();
    }
  }

  Future<void> signIn(Json result) async {
    token = result['token'];
    user = result['user'];
    await _prefs.setString('token', token!);
    await refresh();
  }

  Future<void> signOut() async {
    token = user = addressId = null;
    addresses = [];
    cartCount = 0;
    await _prefs.clear();
    notifyListeners();
  }

  Future<void> refresh() async {
    if (role == 'CUSTOMER' || role == 'CREATOR') {
      addresses = (await api.get('/addresses') as List).cast<Json>();
      if (address == null) addressId = addresses.firstOrNull?['address_id'];
      setCart(await api.get('/cart') as Json);
    }
    notifyListeners();
  }

  void selectAddress(int id) {
    addressId = id;
    _prefs.setInt('address_id', id);
    notifyListeners();
  }

  void setCart(Json cart) {
    cartCount = (cart['lines'] as List).length;
    notifyListeners();
  }
}

class Api {
  final _client = http.Client();

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    if (session.token != null) 'Authorization': 'Bearer ${session.token}',
  };

  Future<dynamic> get(String path) => _send('GET', path);
  Future<dynamic> post(String path, [Json? body, Map<String, String>? headers]) => _send('POST', path, body, headers);
  Future<dynamic> put(String path, Json body) => _send('PUT', path, body);
  Future<dynamic> patch(String path, [Json? body]) => _send('PATCH', path, body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(String method, String path, [Json? body, Map<String, String>? headers]) {
    final request = http.Request(method, Uri.parse('$apiUrl/api$path'))..headers.addAll({..._headers, ...?headers});
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _run(request, const Duration(seconds: 20));
  }

  Future<String> uploadVideo(Uint8List bytes, String name) async {
    final request = http.MultipartRequest('POST', Uri.parse('$apiUrl/api/creator/videos'))
      ..headers.addAll(_headers)
      ..files.add(http.MultipartFile.fromBytes('video', bytes, filename: name));
    return (await _run(request, const Duration(minutes: 5)))['video_url'];
  }

  Future<dynamic> _run(http.BaseRequest request, Duration timeout) async {
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout)).timeout(timeout);
    } on Exception {
      throw ApiException("Can't reach Yumio. Check that the server is running, then try again.");
    }
    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        data = null;
      }
    }
    if (response.statusCode < 400) return data;
    if (response.statusCode == 401 && session.token != null) await session.signOut();
    final map = data is Json ? data : const <String, dynamic>{};
    throw ApiException(map['message'] ?? 'The server could not complete this request.', response.statusCode, map['rule']);
  }
}

final api = Api();
final session = Session();

/// One key per checkout attempt: a repeated request returns the same order.
String uuidV4() {
  final random = Random.secure();
  final b = List.generate(16, (_) => random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

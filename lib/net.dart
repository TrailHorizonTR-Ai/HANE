// Ağ isteği ve küçük anahtar-değer deposu: Windows'ta dart:io, web'de tarayıcı.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'web/webapi.dart' as webapi;

class HttpRes {
  final int status;
  final String body;
  const HttpRes(this.status, this.body);
  bool get ok => status >= 200 && status < 300;
  dynamic get json => body.isEmpty ? null : jsonDecode(body);
}

/// Testlerde değiştirilebilir istek işlevi.
Future<HttpRes> Function(String method, String url, Map<String, String> headers, String? body) httpHandler = _defaultHttp;

Future<HttpRes> httpReq(String method, String url, {Map<String, String> headers = const {}, String? body}) => httpHandler(method, url, headers, body);

Future<HttpRes> _defaultHttp(String method, String url, Map<String, String> headers, String? body) async {
  if (kIsWeb) {
    final r = await webapi.fetchText(method, url, headers, body);
    return HttpRes(r.$1, r.$2);
  }
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final req = await c.openUrl(method, Uri.parse(url));
    headers.forEach((k, v) => req.headers.set(k, v));
    if (body != null) {
      final b = utf8.encode(body);
      req.headers.contentLength = b.length;
      req.add(b);
    }
    final res = await req.close().timeout(const Duration(seconds: 40));
    final text = await res.transform(utf8.decoder).join();
    return HttpRes(res.statusCode, text);
  } finally {
    c.close();
  }
}

/// Küçük ayar/oturum deposu. Windows: %APPDATA%\Butcem\<ad>.json; web: localStorage.
class Kv {
  static String appDir = '';
  static Map<String, String>? _testMem;
  static void useMemory() => _testMem = {};

  static String? get(String key) {
    if (_testMem != null) return _testMem![key];
    if (kIsWeb) return webapi.kvGet(key);
    try {
      final f = File('$appDir${Platform.pathSeparator}$key.json');
      return f.existsSync() ? f.readAsStringSync() : null;
    } catch (_) {
      return null;
    }
  }

  static void set(String key, String value) {
    if (_testMem != null) {
      _testMem![key] = value;
      return;
    }
    if (kIsWeb) return webapi.kvSet(key, value);
    try {
      File('$appDir${Platform.pathSeparator}$key.json').writeAsStringSync(value, flush: true);
    } catch (_) {}
  }

  static void remove(String key) {
    if (_testMem != null) {
      _testMem!.remove(key);
      return;
    }
    if (kIsWeb) return webapi.kvRemove(key);
    try {
      final f = File('$appDir${Platform.pathSeparator}$key.json');
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}

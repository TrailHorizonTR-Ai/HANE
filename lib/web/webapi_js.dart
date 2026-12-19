// Web derlemesi: tarayıcı API'leri (localStorage, fetch) ve web/hane.js içindeki yardımcılar.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

JSObject get _ls => globalContext['localStorage'] as JSObject;

String? kvGet(String key) {
  final v = _ls.callMethod<JSAny?>('getItem'.toJS, key.toJS);
  return v == null ? null : (v as JSString).toDart;
}

void kvSet(String key, String value) => _ls.callMethod<JSAny?>('setItem'.toJS, key.toJS, value.toJS);
void kvRemove(String key) => _ls.callMethod<JSAny?>('removeItem'.toJS, key.toJS);

Future<(int, String)> fetchText(String method, String url, Map<String, String> headers, String? body) async {
  final h = JSObject();
  headers.forEach((k, v) => h[k] = v.toJS);
  final init = JSObject()
    ..['method'] = method.toJS
    ..['headers'] = h;
  if (body != null) init['body'] = body.toJS;
  final resp = await (globalContext.callMethod<JSPromise<JSObject>>('fetch'.toJS, url.toJS, init)).toDart;
  final status = (resp['status'] as JSNumber).toDartInt;
  final text = await (resp.callMethod<JSPromise<JSString>>('text'.toJS)).toDart;
  return (status, text.toDart);
}

JSObject get _hane => globalContext['hane'] as JSObject;

/// Dosya seçtirir (iPhone'da kamera / fotoğraflar / dosyalar). Vazgeçilirse null.
Future<Object?> pickFile(String accept) async {
  final f = await (_hane.callMethod<JSPromise<JSAny?>>('pickFile'.toJS, accept.toJS)).toDart;
  return f;
}

Future<String> fileText(Object file) async => (await ((file as JSObject).callMethod<JSPromise<JSString>>('text'.toJS)).toDart).toDart;
String fileName(Object file) => ((file as JSObject)['name'] as JSString?)?.toDart ?? '';

/// Fotoğrafı tarayıcıda (Tesseract.js) okur; JSON döner: {"pages":[{"rot":"0","text":"..."}]} ya da {"error":"..."}
Future<String> ocrImage(Object file, String rotations) async =>
    (await (_hane.callMethod<JSPromise<JSString>>('ocr'.toJS, file as JSObject, rotations.toJS)).toDart).toDart;

void download(String name, String content, String mime) => _hane.callMethod<JSAny?>('download'.toJS, name.toJS, content.toJS, mime.toJS);

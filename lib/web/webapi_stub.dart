// Windows (yerel) derlemede kullanılır; web işlevleri burada hiç çağrılmaz.
String? kvGet(String key) => null;
void kvSet(String key, String value) {}
void kvRemove(String key) {}
Future<(int, String)> fetchText(String method, String url, Map<String, String> headers, String? body) => throw UnsupportedError('fetchText yalnızca web');
Future<Object?> pickFile(String accept) async => null;
Future<String> fileText(Object file) async => '';
String fileName(Object file) => '';
Future<String> ocrImage(Object file, String rotations) async => '';
void download(String name, String content, String mime) {}

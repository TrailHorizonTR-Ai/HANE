// HTML raporu, Windows'ta yüklü Microsoft Edge ile PDF'e çevirir (ek paket gerekmez).
import 'dart:convert';
import 'dart:io';

String? findEdge() {
  final env = Platform.environment;
  final cands = [
    '${env['ProgramFiles(x86)'] ?? r'C:\Program Files (x86)'}\\Microsoft\\Edge\\Application\\msedge.exe',
    '${env['ProgramFiles'] ?? r'C:\Program Files'}\\Microsoft\\Edge\\Application\\msedge.exe',
    '${env['LOCALAPPDATA'] ?? ''}\\Microsoft\\Edge\\Application\\msedge.exe',
  ];
  for (final c in cands) {
    if (File(c).existsSync()) return c;
  }
  return null;
}

/// Başarılıysa null, değilse hata metni döner.
Future<String?> htmlToPdf(String html, String outPdf, String workDir) async {
  final edge = findEdge();
  if (edge == null) return 'Microsoft Edge bulunamadı. PDF oluşturmak için Edge gerekli.';
  final sep = Platform.pathSeparator;
  final htmlFile = File('$workDir${sep}rapor.html');
  await htmlFile.writeAsString(html, encoding: utf8);
  final out = File(outPdf);
  try {
    if (await out.exists()) await out.delete();
  } catch (_) {
    return 'PDF dosyası açık olduğu için üzerine yazılamadı. Dosyayı kapatıp tekrar dene.';
  }
  final r = await Process.run(edge, [
    '--headless=new',
    '--disable-gpu',
    '--no-first-run',
    '--no-default-browser-check',
    '--disable-extensions',
    '--user-data-dir=$workDir${sep}edge-rapor',
    '--no-pdf-header-footer',
    '--print-to-pdf-no-header',
    '--print-to-pdf=$outPdf',
    Uri.file(htmlFile.path, windows: true).toString(),
  ]);
  for (var i = 0; i < 20 && !await out.exists(); i++) {
    await Future.delayed(const Duration(milliseconds: 250));
  }
  if (!await out.exists()) return 'PDF oluşturulamadı (${r.exitCode}). ${(r.stderr as String? ?? '').split('\n').first}';
  return null;
}

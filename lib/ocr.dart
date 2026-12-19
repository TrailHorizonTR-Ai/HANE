// Windows'un yerleşik OCR motoruyla (Windows.Media.Ocr) fotoğraf ya da PDF okur.
// Ek program gerekmez; PDF sayfaları Windows.Data.Pdf ile görüntüye çevrilir.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;

import 'bordro.dart';

const _script = r'''
param([string]$In, [string]$Out, [string]$Rot = '0')
$ErrorActionPreference = 'Stop'
function Write-Out($obj) { [IO.File]::WriteAllText($Out, (ConvertTo-Json -InputObject $obj -Compress -Depth 8), (New-Object Text.UTF8Encoding $false)) }
try {
  Add-Type -AssemblyName System.Runtime.WindowsRuntime
  $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
  $null = [Windows.Storage.Streams.InMemoryRandomAccessStream, Windows.Storage.Streams, ContentType = WindowsRuntime]
  $null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
  $null = [Windows.Globalization.Language, Windows.Globalization, ContentType = WindowsRuntime]
  $ms = [System.WindowsRuntimeSystemExtensions].GetMethods()
  $asTaskG = $ms | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
  $asTaskA = $ms | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' } | Select-Object -First 1
  function Await($op, [Type]$t) { $task = $asTaskG.MakeGenericMethod($t).Invoke($null, @($op)); $task.Wait(-1) | Out-Null; $task.Result }
  function AwaitA($op) { $task = $asTaskA.Invoke($null, @($op)); $task.Wait(-1) | Out-Null }

  $eng = $null
  try { $eng = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage((New-Object Windows.Globalization.Language 'tr')) } catch {}
  if (-not $eng) { $eng = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages() }
  if (-not $eng) { Write-Out @{ error = 'NO_OCR' }; exit 0 }
  $max = [Windows.Media.Ocr.OcrEngine]::MaxImageDimension

  $rotMap = @{ '0' = [Windows.Graphics.Imaging.BitmapRotation]::None; '90' = [Windows.Graphics.Imaging.BitmapRotation]::Clockwise90Degrees; '180' = [Windows.Graphics.Imaging.BitmapRotation]::Clockwise180Degrees; '270' = [Windows.Graphics.Imaging.BitmapRotation]::Clockwise270Degrees }
  function Get-Bmps($stream, $rots) {
    $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $big = [Math]::Max($dec.PixelWidth, $dec.PixelHeight)
    $s = [Math]::Min(1.0, ($max - 1) / $big)
    $res = New-Object System.Collections.Generic.List[object]
    foreach ($r in $rots) {
      $tr = New-Object Windows.Graphics.Imaging.BitmapTransform
      $tr.ScaledWidth = [uint32][Math]::Floor($dec.PixelWidth * $s)
      $tr.ScaledHeight = [uint32][Math]::Floor($dec.PixelHeight * $s)
      $tr.Rotation = $rotMap[$r]
      $bmp = Await ($dec.GetSoftwareBitmapAsync([Windows.Graphics.Imaging.BitmapPixelFormat]::Bgra8, [Windows.Graphics.Imaging.BitmapAlphaMode]::Premultiplied, $tr, [Windows.Graphics.Imaging.ExifOrientationMode]::RespectExifOrientation, [Windows.Graphics.Imaging.ColorManagementMode]::DoNotColorManage)) ([Windows.Graphics.Imaging.SoftwareBitmap])
      $res.Add(@{ rot = $r; bmp = $bmp })
    }
    $res
  }

  $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($In)) ([Windows.Storage.StorageFile])
  $bmps = New-Object System.Collections.Generic.List[object]
  if ($In.ToLower().EndsWith('.pdf')) {
    $null = [Windows.Data.Pdf.PdfDocument, Windows.Data.Pdf, ContentType = WindowsRuntime]
    $pdf = Await ([Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($file)) ([Windows.Data.Pdf.PdfDocument])
    $n = [Math]::Min([int]$pdf.PageCount, 3)
    for ($i = 0; $i -lt $n; $i++) {
      $page = $pdf.GetPage([uint32]$i)
      $mem = New-Object Windows.Storage.Streams.InMemoryRandomAccessStream
      $opt = New-Object Windows.Data.Pdf.PdfPageRenderOptions
      $opt.DestinationWidth = [uint32][Math]::Min(2800, $max - 1)
      AwaitA ($page.RenderToStreamAsync($mem, $opt))
      foreach ($x in (Get-Bmps $mem @('0'))) { $bmps.Add($x) }
    }
  } else {
    $st = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
    foreach ($x in (Get-Bmps $st ($Rot -split ','))) { $bmps.Add($x) }
  }
  $pages = New-Object System.Collections.Generic.List[object]
  foreach ($bx in $bmps) {
    $b = $bx.bmp
    $res = Await ($eng.RecognizeAsync($b)) ([Windows.Media.Ocr.OcrResult])
    $words = New-Object System.Collections.Generic.List[object]
    foreach ($ln in $res.Lines) { foreach ($wd in $ln.Words) {
      $r = $wd.BoundingRect
      $words.Add(@{ t = $wd.Text; x = $r.X; y = $r.Y; w = $r.Width; h = $r.Height })
    } }
    $ang = 0; if ($res.TextAngle -ne $null) { $ang = [double]$res.TextAngle }
    $pages.Add(@{ angle = $ang; height = $b.PixelHeight; rot = $bx.rot; words = $words.ToArray() })
  }
  Write-Out @{ lang = $eng.RecognizerLanguage.LanguageTag; pages = $pages.ToArray() }
} catch {
  Write-Out @{ error = $_.Exception.Message }
}
''';

class OcrOut {
  final List<Tok> toks;
  final String? error;
  final String? lang;
  const OcrOut(this.toks, {this.error, this.lang});
}

/// [rotations]: fotoğraf için denenecek yönler ("0,90,180,270"); en çok puan alan yön seçilir.
Future<OcrOut> ocrFile(String path, String workDir, {String rotations = '0', int Function(List<Tok>)? score}) async {
  if (kIsWeb || !Platform.isWindows) return const OcrOut([], error: 'OCR yalnızca Windows’ta çalışır.');
  final sep = Platform.pathSeparator;
  final sc = File('$workDir${sep}ocr.ps1');
  final out = File('$workDir${sep}ocr-sonuc.json');
  try {
    await sc.writeAsBytes([0xEF, 0xBB, 0xBF, ...utf8.encode(_script.replaceAll('\n', '\r\n'))]);
    if (await out.exists()) await out.delete();
    await Process.run(
        'powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', sc.path, '-In', path, '-Out', out.path, '-Rot', rotations]);
    if (!await out.exists()) return const OcrOut([], error: 'OCR çalıştırılamadı.');
    final j = jsonDecode(await out.readAsString()) as Map;
    if (j['error'] != null) {
      final e = j['error'].toString();
      return OcrOut([],
          error: e == 'NO_OCR'
              ? 'Windows’ta metin tanıma (OCR) dili bulunamadı. Ayarlar > Saat ve dil > Dil ve bölge’den Türkçe dil paketini ekleyip tekrar dene.'
              : 'Dosya okunamadı: $e');
    }
    final pages = j['pages'] is List ? j['pages'] as List : [j['pages']];
    // yönlere ayır, en iyi yönü seç
    final byRot = <String, List<Map>>{};
    for (final p in pages) {
      if (p is Map) byRot.putIfAbsent('${p['rot'] ?? '0'}', () => []).add(p);
    }
    List<Tok>? best;
    var bestScore = -1;
    for (final group in byRot.values) {
      final t = _toToks(group);
      final sc0 = score != null ? score(t) : t.length;
      if (sc0 > bestScore) {
        bestScore = sc0;
        best = t;
      }
    }
    return OcrOut(best ?? [], lang: j['lang']?.toString());
  } catch (e) {
    return OcrOut([], error: 'Dosya okunamadı: $e');
  }
}

List<Tok> _toToks(List<Map> pages) {
  final toks = <Tok>[];
  var off = 0.0;
  for (final p in pages) {
    final a = -((p['angle'] as num?)?.toDouble() ?? 0) * math.pi / 180;
    final ca = math.cos(a), sa = math.sin(a);
    final ws = p['words'] is List ? p['words'] as List : [p['words']];
    for (final w in ws) {
      if (w is! Map) continue;
      final x = (w['x'] as num).toDouble(), y = (w['y'] as num).toDouble();
      final ww = (w['w'] as num).toDouble(), hh = (w['h'] as num).toDouble();
      // metin açısını düzelt
      final rx = x * ca - y * sa, ry = x * sa + y * ca;
      toks.add(Tok(w['t'].toString(), rx, ry + off, ww, hh));
    }
    off += ((p['height'] as num?)?.toDouble() ?? 5000) + 500;
  }
  return toks;
}

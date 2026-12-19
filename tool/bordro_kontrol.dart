// Bordro okuyucu kontrolü: dart run tool/bordro_kontrol.dart
import 'dart:convert';
import 'dart:io';

import '../lib/bordro.dart';

void main() {
  final j = jsonDecode(File('tool/bordro_ornek_ocr.json').readAsStringSync()) as List;
  final toks = [for (final t in j) Tok(t['t'], (t['x'] as num).toDouble(), (t['y'] as num).toDouble(), (t['w'] as num).toDouble(), (t['h'] as num).toDouble())];
  final (b, w) = parseBordro(toks);
  const enc = JsonEncoder.withIndent('  ');
  print(enc.convert(b));
  print('UYARILAR: $w');
  var bad = 0;
  void eq(String n, Object? got, double want) {
    final g = got is num ? got.toDouble() : -1;
    final ok = (g - want).abs() < 0.005;
    if (!ok) bad++;
    print('${ok ? 'OK  ' : 'HATA'} $n: $got (beklenen $want)');
  }
  eq('brüt', b['brut'], 131358.11);
  eq('net', b['net'], 35660.36);
  eq('sgk', b['sgk'], 17576.84);
  eq('gv', b['gv'], 25242.82);
  eq('dv', b['dv'], 799.63);
  eq('kazanç satırı', (b['kazanc'] as List).length.toDouble(), 12);
  eq('özel kesinti satırı', (b['ozel'] as List).length.toDouble(), 9);
  eq('BES', kesSum(b, 'bes'), 7367.74);
  eq('avans', kesSum(b, 'avans'), 33174.01);
  eq('eline geçen', cashOf(b), 68834.37);
  eq('kum matrah', (b['bilgi'] as Map)['kumMatrah'], 432842.19);
  eq('özel sig ind', (b['bilgi'] as Map)['ozelSigInd'], 5727.96);
  eq('gv indirim', (b['bilgi'] as Map)['gvIndirim'], 3315.70);
  eq('sgk matrah', (b['bilgi'] as Map)['sskMatrah'], 125548.85);
  if (bad > 0 || w.isNotEmpty) exit(1);
  print('Bordro okuyucu kontrolleri geçti.');
}

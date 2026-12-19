// Fiş okuyucu kontrolü: dart run tool/fis_kontrol.dart [klasör]
import 'dart:convert';
import 'dart:io';

import '../lib/bordro.dart';
import '../lib/fis.dart';

var bad = 0;
void eq(String n, Object? got, Object? want) {
  final ok = got is double && want is num ? (got - want).abs() < 0.011 : got == want;
  if (!ok) bad++;
  print('  ${ok ? 'OK  ' : 'HATA'} $n: $got${ok ? '' : ' (beklenen $want)'}');
}

FisResult load(String dir, String n) {
  final j = jsonDecode(File('$dir/$n.json').readAsStringSync()) as List;
  return parseFis([for (final t in j) Tok(t['t'], (t['x'] as num).toDouble(), (t['y'] as num).toDouble(), (t['w'] as num).toDouble(), (t['h'] as num).toDouble())]);
}

void main(List<String> a) {
  final dir = a.isEmpty ? 'tool/fisler' : a.first;
  final suffix = a.length > 1 ? a[1] : '';
  final exp = {
    'rossmann': ['Rossmann', '2026-12-17', 2028.0, 338.0, 3, 'kart', '6667', 'market', {'20': 338.0}],
    'bim': ['BİM', '2026-12-14', 758.33, 7.51, 3, 'kart', '4148', 'market', {'1': 7.51}],
    'alfa': ['Alfa Basım Yayım Dağıtım', '2026-12-13', 230.0, 0.0, 1, 'kart', '6667', 'hobi', {}],
    'ithaki': ['İthaki Yayıncılık Basın', '2026-12-13', 190.0, 0.0, 1, 'kart', '6667', 'hobi', {}],
    'sok': ['ŞOK', '2026-12-14', 876.0, 33.6, 4, 'kart', '4148', 'market', {'20': 26.5, '1': 7.1}],
  };
  for (final e in exp.entries) {
    final r = load(dir, '${e.key}$suffix');
    final v = e.value;
    print('${e.key}: ${r.items.map((x) => '${x['n']}=${(x['p'] as double).toStringAsFixed(2)}[${x['c']}]').join(', ')}');
    eq('mağaza', r.store, v[0]);
    eq('tarih', r.date, v[1]);
    eq('toplam', r.total, v[2]);
    eq('KDV', r.kdvTotal, v[3]);
    eq('kalem sayısı', r.items.length, v[4]);
    eq('ödeme', r.pay, v[5]);
    eq('kart son 4', r.son4, v[6]);
    eq('kategori', r.cat, v[7]);
    final kd = v[8] as Map;
    for (final k in kd.keys) {
      eq('KDV %$k', r.kdv[k], kd[k]);
    }
    final s = r.items.fold(0.0, (a, x) => a + (x['p'] as double));
    eq('kalemler toplamı = fiş toplamı', (s - (r.total ?? 0)).abs() < 0.02, true);
    if (r.warns.isNotEmpty) print('  uyarılar: ${r.warns}');
  }
  print(bad == 0 ? 'Fiş okuyucu kontrolleri geçti.' : '$bad hata');
  if (bad > 0) exit(1);
}

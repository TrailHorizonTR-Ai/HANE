// Vergi hesabının kontrolü: dart run tool/vergi_kontrol.dart
import '../lib/tax.dart';

void check(String name, double got, double want) {
  final ok = (got - want).abs() < 0.02;
  print('${ok ? 'OK  ' : 'HATA'} $name: $got (beklenen $want)');
  if (!ok) throw StateError(name);
}

void main() {
  final asg = yilBordro(2026, List.filled(12, const Maas(false, 33030)));
  for (final b in asg) {
    check('asgari ücret net ay ${b!.month}', b.net, 28075.50);
  }
  final y = tax2026;
  check('tarife 190.000', tariff(y, 190000), 28500);
  check('tarife 400.000', tariff(y, 400000), 70500);
  check('tarife 1.500.000', tariff(y, 1500000), 367500);
  check('tarife 5.300.000', tariff(y, 5300000), 1697500);
  final ist = yilBordro(2026, List.filled(12, const Maas(false, 1000000)));
  final top = ist.fold(0.0, (a, b) => a + b!.gvIstisna);
  check('yıllık asgari ücret GV istisnası', top, 57881.23);
  final b = yilBordro(2026, List.filled(12, const Maas(false, 50000)));
  check('50.000 brüt ocak net', b[0]!.net, 40207.53);
  for (final x in b) {
    print('  ${x!.month}. ay brüt ${x.brut} gv ${x.gv} dv ${x.dv} net ${x.net} dilim %${(x.oran * 100).round()} kum ${x.kumSonra}');
  }
  final n = yilBordro(2026, List.filled(12, const Maas(true, 60000)));
  for (final x in n) {
    check('net 60.000 sabit ay ${x!.month} (brüt ${x.brut})', x.net, 60000);
  }
  gercekBordro();
  print('Tüm kontroller geçti.');
}

/// Kullanıcının gerçek (2025) bordrosuyla karşılaştırma.
void gercekBordro() {
  final b = bordroAy(tax2025, 5, 131358.11, 432842.19 - 106797.82, 0, sgkMatrah: 125548.85, indirim: 5727.96);
  check('gerçek bordro SSK primi', b.sgk, 17576.84);
  check('gerçek bordro işsizlik', b.issizlik, 1255.49);
  check('gerçek bordro GV matrahı', b.matrah, 106797.82);
  check('gerçek bordro GV istisnası', b.gvIstisna, 3315.70);
  check('gerçek bordro gelir vergisi', b.gv, 25242.82);
  check('gerçek bordro DV istisnası', b.dvIstisna, 197.38);
  check('gerçek bordro damga vergisi', b.dv, 799.63);
  check('gerçek bordro yasal kesinti', b.kesinti, 44874.78);
}

// 2026 ücret bordrosu hesabı (Türkiye).
// Kaynak: GVK 103. madde tarifesi, 332 seri no.lu GV Genel Tebliği (31.12.2025 RG),
// 2026 asgari ücret (brüt 33.030 TL), SGK işçi %14, işsizlik işçi %1, damga binde 7,59.
// Bu dosya Flutter'a bağlı değildir; `dart run tool/vergi_kontrol.dart` ile denenebilir.

class TaxYear {
  final int year;
  final List<List<double>> brackets; // [üst sınır, oran]
  final double asgariBrut;
  final double sgkTavan;
  const TaxYear(this.year, this.brackets, this.asgariBrut, this.sgkTavan);
}

const double sgkRate = 0.14;
const double issizlikRate = 0.01;
const double damgaRate = 0.00759;

const tax2026 = TaxYear(
  2026,
  [
    [190000, 0.15],
    [400000, 0.20],
    [1500000, 0.27],
    [5300000, 0.35],
    [double.infinity, 0.40],
  ],
  33030,
  297270,
);

// 2025: 323 seri no.lu GV Genel Tebliği; asgari ücret brüt 26.005,50; SGK tavanı 7,5 kat.
const tax2025 = TaxYear(
  2025,
  [
    [158000, 0.15],
    [330000, 0.20],
    [1200000, 0.27],
    [4300000, 0.35],
    [double.infinity, 0.40],
  ],
  26005.50,
  195041.25,
);

const taxYears = {2025: tax2025, 2026: tax2026};

/// O yıl için parametre yoksa en yakın yılın parametreleri kullanılır.
TaxYear taxFor(int year) {
  if (taxYears.containsKey(year)) return taxYears[year]!;
  final ks = taxYears.keys.toList()..sort();
  return taxYears[year < ks.first ? ks.first : ks.last]!;
}

double _r2(double v) => (v * 100).roundToDouble() / 100;

/// Yıllık kümülatif matraha göre toplam gelir vergisi.
double tariff(TaxYear t, double m) {
  if (m <= 0) return 0;
  var tax = 0.0, prev = 0.0;
  for (final b in t.brackets) {
    final top = b[0], rate = b[1];
    if (m <= top) return tax + (m - prev) * rate;
    tax += (top - prev) * rate;
    prev = top;
  }
  return tax;
}

double rateAt(TaxYear t, double m) {
  for (final b in t.brackets) {
    if (m <= b[0]) return b[1];
  }
  return t.brackets.last[1];
}

class BordroAy {
  final int month; // 1..12
  final double brut, sgk, issizlik, matrah, kumOnce, kumSonra;
  final double gvHesaplanan, gvIstisna, gv;
  final double dvHesaplanan, dvIstisna, dv;
  final double net;
  final double oran; // ay sonunda girilen dilimin oranı
  final bool dilimDegisti;
  const BordroAy({
    required this.month,
    required this.brut,
    required this.sgk,
    required this.issizlik,
    required this.matrah,
    required this.kumOnce,
    required this.kumSonra,
    required this.gvHesaplanan,
    required this.gvIstisna,
    required this.gv,
    required this.dvHesaplanan,
    required this.dvIstisna,
    required this.dv,
    required this.net,
    required this.oran,
    required this.dilimDegisti,
  });
  double get kesinti => sgk + issizlik + gv + dv;
  double get vergi => gv + dv;
}

/// Bir ayın bordrosu. [kum] o aya kadarki kümülatif GV matrahı,
/// [asgKum] o aya kadarki asgari ücret kümülatif matrahı.
/// [sgkMatrah] verilirse SGK primi bunun üzerinden (vergisiz yan haklar hariç) hesaplanır;
/// [indirim] özel sağlık/hayat sigortası gibi GV matrahından düşülen tutardır.
BordroAy bordroAy(TaxYear t, int month, double brut, double kum, double asgKum, {double? sgkMatrah, double indirim = 0}) {
  final sb = sgkMatrah ?? brut;
  final base = sb < t.sgkTavan ? sb : t.sgkTavan;
  final sgk = _r2(base * sgkRate);
  final iss = _r2(base * issizlikRate);
  final matrah = _r2(brut - sgk - iss - indirim);
  final hes = _r2(tariff(t, kum + matrah) - tariff(t, kum));
  final asgMatrah = _r2(t.asgariBrut * (1 - sgkRate - issizlikRate));
  final ist0 = _r2(tariff(t, asgKum + asgMatrah) - tariff(t, asgKum));
  final ist = ist0 < hes ? ist0 : hes;
  final gv = _r2(hes - ist);
  final dvh = _r2(brut * damgaRate);
  final dvi0 = _r2(t.asgariBrut * damgaRate);
  final dvi = dvi0 < dvh ? dvi0 : dvh;
  final dv = _r2(dvh - dvi);
  return BordroAy(
    month: month,
    brut: _r2(brut),
    sgk: sgk,
    issizlik: iss,
    matrah: matrah,
    kumOnce: kum,
    kumSonra: _r2(kum + matrah),
    gvHesaplanan: hes,
    gvIstisna: ist,
    gv: gv,
    dvHesaplanan: dvh,
    dvIstisna: dvi,
    dv: dv,
    net: _r2(brut - sgk - iss - gv - dv),
    oran: rateAt(t, kum + matrah),
    dilimDegisti: rateAt(t, kum + matrah) != rateAt(t, kum <= 0 ? 0.01 : kum),
  );
}

/// Ay için maaş girişi: brüt ya da net.
class Maas {
  final bool net;
  final double tutar;
  const Maas(this.net, this.tutar);
}

/// Net tutardan brüt bulur (ikili arama).
double brutFromNet(TaxYear t, double net, double kum, double asgKum) {
  if (net <= 0) return 0;
  var lo = net, hi = net * 2.2 + 1000;
  while (bordroAy(t, 1, hi, kum, asgKum).net < net) {
    hi *= 1.6;
  }
  for (var i = 0; i < 80; i++) {
    final mid = (lo + hi) / 2;
    if (bordroAy(t, 1, mid, kum, asgKum).net < net) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  var r = _r2(hi);
  for (var i = 0; i < 5 && bordroAy(t, 1, r, kum, asgKum).net < net - 0.004; i++) {
    r = _r2(r + 0.01);
  }
  return r;
}

/// 12 aylık bordro. [aylar] her ay için maaş (null: o ay ücret yok).
/// [gercek]: bordrosu girilmiş aylar; bu aylarda hesap yerine bordrodaki tutarlar kullanılır
/// ve sonraki ayların kümülatif matrahı bordrodan devam eder.
List<BordroAy?> yilBordro(int year, List<Maas?> aylar, {List<BordroAy?>? gercek}) {
  final t = taxFor(year);
  final asgMatrah = _r2(t.asgariBrut * (1 - sgkRate - issizlikRate));
  var kum = 0.0, asgKum = 0.0;
  final out = <BordroAy?>[];
  for (var i = 0; i < 12; i++) {
    final g = gercek?[i];
    if (g != null) {
      out.add(g);
      kum = g.kumSonra;
      asgKum = _r2(asgKum + asgMatrah);
      continue;
    }
    final m = aylar[i];
    if (m == null || m.tutar <= 0) {
      out.add(null);
      continue;
    }
    final brut = m.net ? brutFromNet(t, m.tutar, kum, asgKum) : m.tutar;
    final b = bordroAy(t, i + 1, brut, kum, asgKum);
    out.add(b);
    kum = b.kumSonra;
    asgKum = _r2(asgKum + asgMatrah);
  }
  return out;
}

/// Gerçek bordro tutarlarından BordroAy.
BordroAy fromActual(TaxYear t, int month,
    {required double brut,
    required double sgk,
    required double issizlik,
    required double gv,
    required double dv,
    double? matrah,
    double? kumSonra,
    double kumOnceTahmin = 0,
    double gvIndirim = 0,
    double dvMuaf = 0}) {
  final m = matrah ?? _r2(brut - sgk - issizlik);
  final ks = kumSonra ?? _r2(kumOnceTahmin + m);
  final ko = _r2(ks - m);
  return BordroAy(
    month: month,
    brut: brut,
    sgk: sgk,
    issizlik: issizlik,
    matrah: m,
    kumOnce: ko,
    kumSonra: ks,
    gvHesaplanan: _r2(gv + gvIndirim),
    gvIstisna: gvIndirim,
    gv: gv,
    dvHesaplanan: _r2(dv + dvMuaf),
    dvIstisna: dvMuaf,
    dv: dv,
    net: _r2(brut - sgk - issizlik - gv - dv),
    oran: rateAt(t, ks),
    dilimDegisti: rateAt(t, ks) != rateAt(t, ko <= 0 ? 0.01 : ko),
  );
}

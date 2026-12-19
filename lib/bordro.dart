// Bordro okuma: OCR sözcüklerinden (metin + konum) bordro kalemlerini çıkarır.
// Format, kullanıcının işyeri bordrosuna göre öğretildi (KAZANÇLAR | KESİNTİLER | PERSONEL BİLGİLERİ).
// Bilinmeyen satırlar da sütun konumuna göre kazanç ya da kesinti olarak eklenir.
// Flutter'a bağlı değildir; `dart run tool/bordro_kontrol.dart` ile denenebilir.
import 'dart:math' as math;

class Tok {
  final String t;
  final double x, y, w, h;
  const Tok(this.t, this.x, this.y, this.w, this.h);
  double get cx => x + w / 2;
  double get cy => y + h / 2;
  double get r => x + w;
}

/// Türkçe harfleri sadeleştirip yalnızca harf/rakam bırakır.
String normKey(String s) {
  const m = {
    'İ': 'I', 'I': 'I', 'ı': 'I', 'i': 'I', 'Ş': 'S', 'ş': 'S', 'Ğ': 'G', 'ğ': 'G', //
    'Ü': 'U', 'ü': 'U', 'Ö': 'O', 'ö': 'O', 'Ç': 'C', 'ç': 'C', 'Â': 'A', 'â': 'A',
  };
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final c = m[ch] ?? ch.toUpperCase();
    if (RegExp(r'[A-Z0-9]').hasMatch(c)) b.write(c);
  }
  return b.toString();
}

/// "57.027,43", "3315,70", "*262,80", OCR'ın virgülü noktaya çevirdiği "57.027.43" ...
double? moneyOf(String raw) {
  var s = raw.replaceAll(RegExp(r'[|*!:;]'), '').trim();
  s = s.replaceAll(RegExp(r'[Oo]'), '0');
  final m = RegExp(r'^-?(\d{1,3}(?:[.,]\d{3})*|\d+)[.,](\d{2})$').firstMatch(s);
  if (m == null) return null;
  final whole = m.group(1)!.replaceAll(RegExp(r'[.,]'), '');
  return double.tryParse('$whole.${m.group(2)}');
}

int _lev(String a, String b) {
  final dp = List.generate(a.length + 1, (i) => List.filled(b.length + 1, 0));
  for (var i = 0; i <= a.length; i++) {
    dp[i][0] = i;
  }
  for (var j = 0; j <= b.length; j++) {
    dp[0][j] = j;
  }
  for (var i = 1; i <= a.length; i++) {
    for (var j = 1; j <= b.length; j++) {
      dp[i][j] = math.min(math.min(dp[i - 1][j] + 1, dp[i][j - 1] + 1), dp[i - 1][j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1));
    }
  }
  return dp[a.length][b.length];
}

/// Bilinen etiketler: anahtar -> (bölüm, alan, görünen ad, tür)
/// bölüm: kaz (kazanç), yasal, ozel (özel kesinti), top (toplam), bilgi
const known = <String, List<String>>{
  // kazançlar
  'NORMALCALISMA': ['kaz', '', 'Normal çalışma', 'ucret'],
  'HAFTATATILI': ['kaz', '', 'Hafta tatili', 'ucret'],
  'GENELTATIL': ['kaz', '', 'Genel tatil', 'ucret'],
  'YILLIKUCRIZIN': ['kaz', '', 'Yıllık ücretli izin', 'ucret'],
  'KARSSSKIST': ['kaz', '', 'Karşılıksız SSK istirahati', 'ucret'],
  'UCRSOSIZIN': ['kaz', '', 'Ücretli sosyal izin', 'ucret'],
  'FAZLAMESAI': ['kaz', '', 'Fazla mesai', 'ikramiye'],
  'IKRAMIYE': ['kaz', '', 'İkramiye', 'ikramiye'],
  'PRIM': ['kaz', '', 'Prim', 'ikramiye'],
  'SAGLIKSIGORTASIVRGSZ': ['kaz', '', 'Sağlık sigortası (vergisiz)', 'yanhak'],
  'AYAKKABIPARASI': ['kaz', '', 'Ayakkabı parası', 'yardim'],
  'HAYATSIGORTASIVRGLI': ['kaz', '', 'Hayat sigortası (vergili)', 'yanhak'],
  'HAYATSIGORTASIVRGSIZ': ['kaz', '', 'Hayat sigortası (vergisiz)', 'yanhak'],
  'BESISVERENPAYIVRGSZ': ['kaz', '', 'BES işveren payı (vergisiz)', 'yanhak'],
  'YAKACAKYARDIMI': ['kaz', '', 'Yakacak yardımı', 'yardim'],
  'YEMEKYARDIMI': ['kaz', '', 'Yemek yardımı', 'yardim'],
  'YOLYARDIMI': ['kaz', '', 'Yol yardımı', 'yardim'],
  'TOPLAMGUN': ['bilgi', 'toplamGun', 'Toplam gün', ''],
  // yasal kesintiler
  'SSKPRIMI': ['yasal', 'sgk', 'SSK primi', ''],
  'ISSIZSIGPRIMI': ['yasal', 'issizlik', 'İşsizlik sigortası primi', ''],
  'GELIRVERGISI': ['yasal', 'gv', 'Gelir vergisi', ''],
  'DAMGAVERGISI': ['yasal', 'dv', 'Damga vergisi', ''],
  'YASALKESTOPLAMI': ['top', 'yasalToplam', 'Yasal kesinti toplamı', ''],
  // özel kesintiler
  '15AVANSI': ['ozel', '', '15 avansı', 'avans'],
  'SAGLIKSIGSIRKET': ['ozel', '', 'Sağlık sigortası (şirket)', 'sigorta'],
  'HAYATSIGSIRKET': ['ozel', '', 'Hayat sigortası (şirket)', 'sigorta'],
  'KANTINKESINTISI': ['ozel', '', 'Kantin kesintisi', 'diger'],
  'AGGESISVERENPAYI': ['ozel', '', 'AGGES işveren payı', 'bes'],
  'OTOMATIKBESCALISAN': ['ozel', '', 'Otomatik BES (çalışan)', 'bes'],
  'AGGESCALISANPAYI': ['ozel', '', 'AGGES çalışan payı', 'bes'],
  'AYAKKABIYARDAVANSI': ['ozel', '', 'Ayakkabı yardımı avansı', 'avans'],
  'PERSONELBORCU': ['ozel', '', 'Personel borcu', 'borc'],
  'OZELKESTOPLAMI': ['top', 'ozelToplam', 'Özel kesinti toplamı', ''],
  // toplamlar
  'BRUTTOPLAMI': ['top', 'brut', 'Brüt toplamı', ''],
  'KESINTITOPLAMI': ['top', 'kesinti', 'Kesinti toplamı', ''],
  'NETODENEN': ['top', 'net', 'Net ödenen', ''],
  // personel bilgileri
  'SIGGUNU': ['bilgi', 'sigGun', 'Sigorta günü', ''],
  'GUNSSKMATR': ['bilgi', 'gunSskMatrah', 'Günlük SSK matrahı', ''],
  'SSKMAT': ['bilgi', 'sskMatrah', 'SSK matrahı', ''],
  'SSKORANI': ['bilgi', 'sskOran', 'SSK oranı', ''],
  'GVERGIMATR': ['bilgi', 'gvMatrah', 'Gelir vergisi matrahı', ''],
  'KUMVERMATR': ['bilgi', 'kumMatrah', 'Kümülatif vergi matrahı', ''],
  'KUMGELVERG': ['bilgi', 'kumGv', 'Kümülatif gelir vergisi', ''],
  'ISSIZSIGISV': ['bilgi', 'issizIsveren', 'İşsizlik sigortası işveren', ''],
  'SSKISVEREN': ['bilgi', 'sskIsveren', 'SSK işveren', ''],
  'YENIOZSIGIND': ['bilgi', 'ozelSigInd', 'Özel sigorta indirimi', ''],
  'KUMYENIOZSIG': ['bilgi', 'kumOzelSigInd', 'Kümülatif özel sigorta indirimi', ''],
  'ESKIOZSIGIND': ['bilgi', 'eskiOzelSigInd', 'Eski özel sigorta indirimi', ''],
  'DEVIRMAT': ['bilgi', 'devirMatrah', 'Devir matrah', ''],
  'GELIRVERGISIINDIRIMI': ['bilgi', 'gvIndirim', 'Gelir vergisi indirimi (asgari ücret istisnası)', ''],
  'DVMATRAHMUAFIYETI': ['bilgi', 'dvMuaf', 'Damga vergisi muafiyeti', ''],
  'KUMGELIRVERINDIRIMI': ['bilgi', 'kumGvIndirim', 'Kümülatif gelir vergisi indirimi', ''],
};

/// Bilinmeyen etiketin türünü adından tahmin eder.
String guessType(String section, String name) {
  final k = normKey(name);
  if (section == 'ozel') {
    if (k.contains('AVANS')) return 'avans';
    if (k.contains('BES') || k.contains('AGGES') || k.contains('EMEKLI')) return 'bes';
    if (k.contains('SIG')) return 'sigorta';
    if (k.contains('BORC') || k.contains('KREDI') || k.contains('ICRA') || k.contains('NAFAKA')) return 'borc';
    return 'diger';
  }
  if (k.contains('IKRAM') || k.contains('PRIM') || k.contains('MESAI') || k.contains('BONUS')) return 'ikramiye';
  if (k.contains('VRGSZ') || k.contains('VRGSIZ') || k.contains('SIGORTA') || k.contains('BES')) return 'yanhak';
  if (k.contains('YARD') || k.contains('PARASI')) return 'yardim';
  return 'ucret';
}

const kazTypes = {'ucret': 'Ücret', 'ikramiye': 'İkramiye / prim', 'yardim': 'Yardım', 'yanhak': 'Yan hak (sigorta, BES)'};
const kesTypes = {'avans': 'Avans (önceden ödendi)', 'bes': 'BES / emeklilik', 'sigorta': 'Sigorta', 'borc': 'Borç ödemesi', 'diger': 'Diğer'};

/// En yakın bilinen etiket (yoksa null).
String? matchKnown(String label) {
  final k = normKey(label);
  if (k.length < 3) return null;
  if (known.containsKey(k)) return k;
  String? best;
  var bestD = 1 << 30;
  for (final key in known.keys) {
    final dd = _lev(k, key);
    if (dd < bestD) {
      bestD = dd;
      best = key;
    }
  }
  final lim = k.length <= 6 ? 1 : (k.length <= 12 ? 2 : 3);
  return bestD <= lim ? best : null;
}

class Segment {
  final String label;
  final List<double> nums;
  final double x, y, xEnd;
  Segment(this.label, this.nums, this.x, this.y, this.xEnd);
}

/// Sözcükleri satırlara ayırır (eğik fotoğraflara dayanıklı: yan yana sözcükler zincirlenir).
List<List<Tok>> rows(List<Tok> toks) {
  final ts = toks.where((t) => t.t.trim().isNotEmpty).toList()..sort((a, b) => a.x.compareTo(b.x));
  if (ts.isEmpty) return [];
  final hs = ts.map((t) => t.h).toList()..sort();
  final mh = hs[hs.length ~/ 2];
  final parent = List.generate(ts.length, (i) => i);
  int find(int i) => parent[i] == i ? i : (parent[i] = find(parent[i]));
  for (var i = 0; i < ts.length; i++) {
    // sağdaki en yakın, aynı hizadaki sözcük
    var best = -1;
    var bestGap = double.infinity;
    for (var j = 0; j < ts.length; j++) {
      if (j == i) continue;
      final gap = ts[j].x - ts[i].r;
      if (gap < -mh * 0.5 || gap > mh * 30) continue;
      final dy = (ts[j].cy - ts[i].cy).abs();
      if (dy > mh * 0.55) continue;
      final score = gap + dy * 8;
      if (score < bestGap) {
        bestGap = score;
        best = j;
      }
    }
    if (best >= 0) parent[find(best)] = find(i);
  }
  final groups = <int, List<Tok>>{};
  for (var i = 0; i < ts.length; i++) {
    groups.putIfAbsent(find(i), () => []).add(ts[i]);
  }
  final out = groups.values.map((g) => g..sort((a, b) => a.x.compareTo(b.x))).toList();
  out.sort((a, b) => a.first.cy.compareTo(b.first.cy));
  return out;
}

/// Satırı "etiket + sayılar" parçalarına böler.
List<Segment> segments(List<Tok> row) {
  final out = <Segment>[];
  final lbl = <Tok>[];
  final nums = <double>[];
  double? xEnd;
  void flush() {
    if (lbl.isNotEmpty && nums.isNotEmpty) {
      out.add(Segment(lbl.map((t) => t.t).join(' ').replaceAll(RegExp(r'[|*]'), '').trim(), List.of(nums), lbl.first.x, lbl.first.cy, xEnd ?? lbl.last.r));
    }
    lbl.clear();
    nums.clear();
  }

  for (final t in row) {
    final parts = t.t.split('|');
    for (final p in parts) {
      final s = p.trim();
      if (s.isEmpty || RegExp(r'^[-=*_.]+$').hasMatch(s)) {
        if (p != parts.last) {
          flush();
        }
        continue;
      }
      final v = moneyOf(s);
      if (v != null) {
        nums.add(v);
        xEnd = t.r;
      } else {
        if (nums.isNotEmpty) flush();
        lbl.add(Tok(s, t.x, t.y, t.w, t.h));
      }
    }
    if (t.t.trim().endsWith('|')) flush();
  }
  flush();
  return out;
}

double _r2(double v) => (v * 100).roundToDouble() / 100;

/// OCR sözcüklerinden bordro kaydı çıkarır. Dönüş: (kayıt, uyarılar)
(Map<String, dynamic>, List<String>) parseBordro(List<Tok> toks) {
  final rs = rows(toks);
  // sütun sınırları: başlıklardan
  double? xKes, xBilgi;
  for (final t in toks) {
    final k = normKey(t.t);
    if (k.startsWith('KESINTILER')) xKes ??= t.x;
    if (k.startsWith('PERSONEL')) xBilgi ??= t.x;
  }
  final kaz = <Map<String, dynamic>>[];
  final ozel = <Map<String, dynamic>>[];
  final yasal = <String, dynamic>{};
  final top = <String, dynamic>{};
  final bilgi = <String, dynamic>{};
  final unknownInfo = <String>[];
  for (final r in rs) {
    for (final sg in segments(r)) {
      final key = matchKnown(sg.label);
      final amt = sg.nums.last;
      if (key != null) {
        final k = known[key]!;
        switch (k[0]) {
          case 'kaz':
            kaz.add({'ad': k[2], 'tutar': amt, 'tur': k[3], if (sg.nums.length > 1) 'gun': sg.nums.first});
          case 'ozel':
            ozel.add({'ad': k[2], 'tutar': amt, 'tur': k[3]});
          case 'yasal':
            yasal[k[1]] = amt;
          case 'top':
            top[k[1]] = amt;
          case 'bilgi':
            bilgi[k[1]] = amt;
        }
        continue;
      }
      // bilinmeyen: sütuna göre
      final x = sg.x;
      final name = sg.label.isEmpty ? 'Kalem' : sg.label;
      if (xBilgi != null && x >= xBilgi - 20) {
        unknownInfo.add(name);
      } else if (xKes != null && x >= xKes - 20) {
        ozel.add({'ad': name, 'tutar': amt, 'tur': guessType('ozel', name)});
      } else {
        kaz.add({'ad': name, 'tutar': amt, 'tur': guessType('kaz', name), if (sg.nums.length > 1) 'gun': sg.nums.first});
      }
    }
  }
  // sıfır tutarlı kazanç satırlarını at
  kaz.removeWhere((e) => (e['tutar'] as double) == 0);
  ozel.removeWhere((e) => (e['tutar'] as double) == 0);

  final rec = <String, dynamic>{
    'kind': 'bordro',
    'kazanc': kaz,
    'ozel': ozel,
    'sgk': yasal['sgk'] ?? 0.0,
    'issizlik': yasal['issizlik'] ?? 0.0,
    'gv': yasal['gv'] ?? 0.0,
    'dv': yasal['dv'] ?? 0.0,
    'brut': top['brut'] ?? _r2(kaz.fold(0.0, (a, e) => a + (e['tutar'] as double))),
    'net': top['net'] ?? 0.0,
    'bilgi': bilgi,
  };
  return (rec, checkBordro(rec, top: top));
}

/// Tutarlılık kontrolleri (okunan toplamlarla).
List<String> checkBordro(Map<String, dynamic> b, {Map<String, dynamic> top = const {}}) {
  double n(Object? v) => v is num ? v.toDouble() : 0;
  final w = <String>[];
  final kaz = (b['kazanc'] as List).fold(0.0, (a, e) => a + n(e['tutar']));
  final oz = (b['ozel'] as List).fold(0.0, (a, e) => a + n(e['tutar']));
  final yasal = n(b['sgk']) + n(b['issizlik']) + n(b['gv']) + n(b['dv']);
  final brut = n(b['brut']), net = n(b['net']);
  if ((kaz - brut).abs() > 0.05)
    w.add('Kazanç kalemlerinin toplamı (${_f(kaz)}) brüt toplamla (${_f(brut)}) tutmuyor; eksik ya da yanlış okunmuş bir kazanç satırı olabilir.');
  if (top['yasalToplam'] != null && (n(top['yasalToplam']) - yasal).abs() > 0.05) {
    w.add('Yasal kesintilerin toplamı (${_f(yasal)}) bordrodaki yasal kesinti toplamıyla (${_f(n(top['yasalToplam']))}) tutmuyor.');
  }
  if (top['ozelToplam'] != null && (n(top['ozelToplam']) - oz).abs() > 0.05) {
    w.add('Özel kesintilerin toplamı (${_f(oz)}) bordrodaki özel kesinti toplamıyla (${_f(n(top['ozelToplam']))}) tutmuyor.');
  }
  if (net <= 0) {
    w.add('Net ödenen tutar okunamadı.');
  } else if ((brut - yasal - oz - net).abs() > 0.05) {
    w.add('Brüt − kesintiler (${_f(brut - yasal - oz)}) net ödenenle (${_f(net)}) tutmuyor.');
  }
  for (final k in ['sgk', 'gv']) {
    if (n(b[k]) <= 0) w.add('${k == 'sgk' ? 'SSK primi' : 'Gelir vergisi'} okunamadı.');
  }
  return w;
}

String _f(double v) {
  final s = v.toStringAsFixed(2).split('.');
  final w = s[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '$w,${s[1]}';
}

// ---- bordrodan türetilen tutarlar ----
double _n(Object? v) => v is num ? v.toDouble() : 0;
double kesSum(Map b, String tur) => (b['ozel'] as List? ?? const []).where((e) => e['tur'] == tur).fold(0.0, (a, e) => a + _n(e['tutar']));
double kazSum(Map b, String tur) => (b['kazanc'] as List? ?? const []).where((e) => e['tur'] == tur).fold(0.0, (a, e) => a + _n(e['tutar']));
double yasalSum(Map b) => _n(b['sgk']) + _n(b['issizlik']) + _n(b['gv']) + _n(b['dv']);

/// Bu ay eline geçen nakit: net ödenen + ay içinde avans olarak alınanlar.
double cashOf(Map b) => _n(b['net']) + kesSum(b, 'avans');

const _ayAdlari = ['OCAK', 'SUBAT', 'MART', 'NISAN', 'MAYIS', 'HAZIRAN', 'TEMMUZ', 'AGUSTOS', 'EYLUL', 'EKIM', 'KASIM', 'ARALIK'];

/// Bordrodaki dönemi bulmaya çalışır ("2025/04", "04.2025", "NİSAN 2025" ...). Bulamazsa null.
String? detectMonth(List<Tok> toks) {
  final words = [...toks]..sort((a, b) => a.cy != b.cy ? a.cy.compareTo(b.cy) : a.x.compareTo(b.x));
  final text = words.map((t) => t.t).join(' ');
  String fmt(int y, int m) => '$y-${m.toString().padLeft(2, '0')}';
  final a = RegExp(r'\b(20\d\d)\s*[/.\-]\s*(0?[1-9]|1[0-2])\b').firstMatch(text);
  if (a != null) return fmt(int.parse(a.group(1)!), int.parse(a.group(2)!));
  final b = RegExp(r'\b(0?[1-9]|1[0-2])\s*[/.\-]\s*(20\d\d)\b').firstMatch(text);
  if (b != null) return fmt(int.parse(b.group(2)!), int.parse(b.group(1)!));
  final n = words.map((t) => normKey(t.t)).toList();
  for (var i = 0; i < n.length - 1; i++) {
    final m = _ayAdlari.indexOf(n[i]);
    final y = int.tryParse(n[i + 1]);
    if (m >= 0 && y != null && y >= 2000 && y < 2100) return fmt(y, m + 1);
  }
  return null;
}

// Fiş okuma: OCR sözcüklerinden yazar kasa fişi / e-arşiv fatura bilgilerini çıkarır.
// Örnek formatlar: Rossmann, BİM (e-arşiv), ŞOK, kitapçı fişleri (TOPLAM / TOP, %0 KDV).
// Flutter'a bağlı değildir; `dart run tool/fis_kontrol.dart` ile denenebilir.
import 'bordro.dart' show Tok, rows, normKey;

/// Türkçe harfleri sadeleştirip büyük harfe çevirir; boşluk ve noktalama kalır.
String fold(String s) {
  const m = {
    'İ': 'I', 'ı': 'I', 'i': 'I', 'Ş': 'S', 'ş': 'S', 'Ğ': 'G', 'ğ': 'G', //
    'Ü': 'U', 'ü': 'U', 'Ö': 'O', 'ö': 'O', 'Ç': 'C', 'ç': 'C', 'Â': 'A', 'â': 'A',
  };
  final b = StringBuffer();
  for (final ch in s.split('')) {
    b.write(m[ch] ?? ch.toUpperCase());
  }
  return b.toString();
}

String _trLower(String s) => s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

/// "KAŞAR TAZE 700G" -> "Kaşar Taze 700g". Türkçe harf içermeyen fişlerde (BINGO) I -> i.
String titleTr(String s) {
  final tr = RegExp('[İıŞşĞğÜüÖöÇç]').hasMatch(s);
  return s.split(' ').where((w) => w.isNotEmpty).map((w) {
    final l = tr ? _trLower(w) : w.toLowerCase();
    final c0 = l[0];
    final f = c0 == 'i' ? (tr ? 'İ' : 'I') : (c0 == 'ı' ? 'I' : c0.toUpperCase());
    return f + l.substring(1);
  }).join(' ');
}

int _lev(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final c = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + c].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

class FisLine {
  final String text;
  final String up; // fold edilmiş
  const FisLine(this.text, this.up);
}

/// Satır sonundaki tutar: "*1699,00", "*2.547,00", "*-86,00", "*220,00-D", "750.82"
final _amtEnd = RegExp(r'([*+x×#]?)\s*(-?)\s*(\d{1,3}(?:[.,]\d{3})+|\d+)[.,](\d{2})\s*(-\s*D?|D)?\s*(TL|₺)?$');

class Amt {
  final double v;
  final bool star;
  final String rest; // tutardan önceki metin
  const Amt(this.v, this.star, this.rest);
}

Amt? amtAtEnd(String line) {
  final m = _amtEnd.firstMatch(line.trimRight());
  if (m == null) return null;
  final whole = m.group(3)!.replaceAll(RegExp(r'[.,]'), '');
  var v = double.parse('$whole.${m.group(4)}');
  if (m.group(2) == '-' || (m.group(5) ?? '').contains('-') || (m.group(5) ?? '') == 'D') v = -v;
  return Amt(v, (m.group(1) ?? '').isNotEmpty, line.substring(0, m.start).trimRight());
}

/// Ürün türü sözlüğü (market alt kategorileri). Anahtarlar fold edilmiş kelime başlangıçlarıdır.
const _kw = <String, List<String>>{
  'temizlik': [
    'DETERJAN',
    'BULAS',
    'CAMAS',
    'YUMUSAT',
    'TEMIZLE',
    'CAMASIR SUYU',
    'KAGIT HAVLU',
    'TUVALET KAG',
    'PECETE',
    'COP TORBA',
    'SUNGER',
    'ARAP SABUN',
    'DOMESTOS',
    'ACE ',
    'FAIRY',
    'PRIL',
    'ARIEL',
    'OMO ',
    'PERSIL',
    'BINGO',
    'ABC ',
    'CIF ',
    'VIKING',
    'SELPAK',
    'SOLO',
    'FAMILIA',
    'PAPIA'
  ],
  'bakim': [
    'SAMPUAN',
    'KREM ',
    'KREMI',
    'CRE',
    'DIS MACUN',
    'DIS FIRCA',
    'DEODORANT',
    'DEO ',
    'PARFUM',
    'RUJ',
    'LIP ',
    'MASKARA',
    'RIMEL',
    'FONDOTEN',
    'OJE',
    'LOSYON',
    'TIRAS',
    'JILET',
    'PED ',
    'PAMUK',
    'SABUN',
    'DUS JEL',
    'SAC ',
    'TONIK',
    'SERUM',
    'FLORMAR',
    'NIVEA',
    'LOREAL',
    'GARNIER',
    'DOVE',
    'COLGATE',
    'SENSODYNE',
    'GILLETTE',
    'ORKID',
    'ELIDOR',
    'PANTENE',
    'HEAD',
    'MAYBELLINE',
    'GOLDEN ROSE',
    'NOTE ',
    'PASTEL',
    'ALTHEA',
    'MAKYAJ',
    'KOZMETIK'
  ],
  'bebek': ['BEBEK', 'BEZ ', 'PREMA', 'MOLFIX', 'PAMPERS', 'BIBERON', 'EMZIK', 'ISLAK MENDIL'],
  'evcil': ['KEDI', 'KOPEK', 'KUM ', 'PROPLAN', 'WHISKAS', 'FELIX', 'PEDIGREE', 'MAMA '],
  'icecek': [
    'MADEN SU',
    'MADEN S',
    'SU ',
    'SODA',
    'KOLA',
    'COLA',
    'GAZOZ',
    'MEYVE SU',
    'SUYU',
    'CAY',
    'KAHVE',
    'NESCAFE',
    'SALEP',
    'ENERJI',
    'REDBULL',
    'ICE TEA',
    'LIMONATA',
    'SPRITE',
    'FANTA',
    'PEPSI',
    'ERIKLI',
    'HAYAT',
    'PINAR SU',
    'BEYPAZARI',
    'KIZILAY',
    'ULUDAG'
  ],
  'sut': [
    'SUT',
    'YOGURT',
    'YOGHURT',
    'AYRAN',
    'PEYNIR',
    'PEYN',
    'KASAR',
    'LABNE',
    'TEREYAG',
    'TEREYA',
    'KAYMAK',
    'YUMURTA',
    'ZEYTIN ',
    'BAL ',
    'RECEL',
    'KREM PEYNIR',
    'KEFIR',
    'ICIM',
    'SUTAS',
    'PINAR',
    'TORKU',
    'EKER',
    'TAHIN',
    'PEKMEZ',
    'HELVA',
    'NUTELLA',
    'SURME'
  ],
  'et': [
    'PILIC',
    'TAVUK',
    'BONFILE',
    'KIYMA',
    'KUSBASI',
    'DANA',
    'KUZU',
    'ET ',
    'BIFTEK',
    'KOFTE',
    'SUCUK',
    'SALAM',
    'SOSIS',
    'PASTIRMA',
    'BALIK',
    'SOMON',
    'HAMSI',
    'LEVREK',
    'CIPURA',
    'TON BALIG',
    'BUT ',
    'KANAT',
    'BAGET',
    'GOGUS',
    'BANVIT',
    'KESKINOGLU',
    'NAMET',
    'PINAR ET'
  ],
  'meyve': [
    'DOMATES',
    'SALATALIK',
    'BIBER',
    'PATATES',
    'SOGAN',
    'SARIMSAK',
    'ELMA',
    'MUZ',
    'PORTAKAL',
    'LIMON',
    'MANDALINA',
    'MEYVE',
    'SEBZE',
    'MARUL',
    'MAYDANOZ',
    'DEREOTU',
    'ROKA',
    'HAVUC',
    'PATLICAN',
    'KABAK',
    'CILEK',
    'UZUM',
    'ARMUT',
    'KARPUZ',
    'KAVUN',
    'ISPANAK',
    'BROKOLI',
    'LAHANA',
    'NAR ',
    'KIVI',
    'AVOKADO',
    'MANTAR',
    'TURP',
    'PIRASA',
    'FASULYE TAZE',
    'BAMYA'
  ],
  'firin': ['EKMEK', 'SIMIT', 'POGACA', 'LAVAS', 'YUFKA', 'GALETA', 'BAZLAMA', 'PIDE', 'TOST EKM', 'CORBA EKM', 'BOREK', 'ACMA'],
  'atistirmalik': [
    'CIKOLATA',
    'BISKUVI',
    'CIPS',
    'GOFRET',
    'KRAKER',
    'KEK ',
    'DONDURMA',
    'LOKUM',
    'SEKERLEME',
    'JELIBON',
    'KURUYEMIS',
    'FISTIK',
    'FINDIK',
    'BADEM',
    'CEKIRDEK',
    'ULKER',
    'ETI ',
    'NESTLE',
    'MILKA',
    'TORKU',
    'PATLAMIS',
    'BAR '
  ],
  'temel': [
    'MAKARNA',
    'PIRINC',
    'BULGUR',
    'UN ',
    'SEKER',
    'TUZ',
    'AYCICEK',
    'ZEYTINYAG',
    'SIVI YAG',
    'YAG ',
    'SALCA',
    'MERCIMEK',
    'NOHUT',
    'FASULYE',
    'KONSERVE',
    'SOS',
    'KETCAP',
    'MAYONEZ',
    'BAHARAT',
    'PUL BIBER',
    'KARABIBER',
    'IRMIK',
    'NISASTA',
    'MAYA',
    'SIRKE',
    'CORBA',
    'ERISTE',
    'SEHRIYE',
    'YULAF',
    'MUSLI',
    'MISIR',
    'BARILLA',
    'FILIZ',
    'TAT ',
    'TAMEK'
  ],
};

/// Ürün adından market alt kategorisi tahmini. [learned]: normKey(ad) -> tür.
String guessItem(String name, {Map learned = const {}, String fallback = 'diger'}) {
  final l = learned[normKey(name)];
  if (l is String) return l;
  final u = ' ${fold(name).replaceAll(RegExp(r'[^A-Z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim()} ';
  for (final e in _kw.entries) {
    for (final k in e.value) {
      final kk = fold(k);
      // kelime başında eşleşme
      if (kk.endsWith(' ') ? u.contains(' $kk') : RegExp('(^| )${RegExp.escape(kk)}').hasMatch(u.trim())) return e.key;
    }
  }
  return fallback;
}

// mağaza zincirleri: fold edilmiş anahtar -> (görünen ad, kategori, alt tür / ürün varsayılanı)
const _chains = <String, List<String>>{
  'BIM': ['BİM', 'market', ''],
  'SOK MARKET': ['ŞOK', 'market', ''],
  'A101': ['A101', 'market', ''],
  'MIGROS': ['Migros', 'market', ''],
  'CARREFOUR': ['CarrefourSA', 'market', ''],
  'HAKMAR': ['Hakmar', 'market', ''],
  'FILE MARKET': ['File', 'market', ''],
  'METRO GROSS': ['Metro', 'market', ''],
  'MACROCENTER': ['Macrocenter', 'market', ''],
  'TARIM KREDI': ['Tarım Kredi', 'market', ''],
  'ONUR MARKET': ['Onur Market', 'market', ''],
  'BIZIM TOPTAN': ['Bizim Toptan', 'market', ''],
  'MOPAS': ['Mopaş', 'market', ''],
  'ROSSMANN': ['Rossmann', 'market', 'bakim'],
  'WATSONS': ['Watsons', 'market', 'bakim'],
  'GRATIS': ['Gratis', 'market', 'bakim'],
  'EVE ': ['Eve', 'market', 'bakim'],
  'OPET': ['Opet', 'arac', 'yakit'],
  'SHELL': ['Shell', 'arac', 'yakit'],
  'PETROL OFISI': ['Petrol Ofisi', 'arac', 'yakit'],
  'BP ': ['BP', 'arac', 'yakit'],
  'TOTAL': ['TotalEnergies', 'arac', 'yakit'],
  'AYTEMIZ': ['Aytemiz', 'arac', 'yakit'],
  'ECZANE': ['Eczane', 'saglik', ''],
  'STARBUCKS': ['Starbucks', 'yeme', ''],
  'KAHVE DUNYASI': ['Kahve Dünyası', 'yeme', ''],
  'BURGER KING': ['Burger King', 'yeme', ''],
  'MC DONALD': ['McDonald’s', 'yeme', ''],
  'MCDONALD': ['McDonald’s', 'yeme', ''],
  'DOMINOS': ['Domino’s', 'yeme', ''],
  'LC WAIKIKI': ['LC Waikiki', 'giyim', ''],
  'DEFACTO': ['DeFacto', 'giyim', ''],
  'KOTON': ['Koton', 'giyim', ''],
  'ZARA': ['Zara', 'giyim', ''],
  'MAVI': ['Mavi', 'giyim', ''],
  'DECATHLON': ['Decathlon', 'hobi', 'diger'],
  'D&R': ['D&R', 'hobi', 'diger'],
  'IKEA': ['IKEA', 'ev', ''],
  'KOCTAS': ['Koçtaş', 'ev', ''],
  'TEKNOSA': ['Teknosa', 'ev', ''],
  'MEDIAMARKT': ['MediaMarkt', 'ev', ''],
};

const _skipHeader = ['TESEKKUR', 'HOSGELDIN', 'HOS GELDIN', 'E-ARSIV', 'E ARSIV', 'FATURA', 'BILGI FISI', 'MALI DEGERI', 'BELGE'];
const _companyWords = {
  'A.S.',
  'AS',
  'A.S',
  'T.A.S.',
  'TAS',
  'LTD',
  'LTD.',
  'STI',
  'STI.',
  'LTD.STI.',
  'TIC.',
  'TIC',
  'SAN.',
  'SAN',
  'VE',
  'MAG.',
  'MAG.TIC.LTD.STI.',
  'SAN.TIC.A.S.',
  'TIC.SAN',
  'MAGAZALARI',
  'MAGAZACILIK',
  'TICARET',
  'SANAYI',
  'PAZARLAMA',
  'T.A.S'
};

class FisResult {
  String? store, storeKey, date;
  double? total, kdvTotal;
  final Map<String, double> kdv = {};
  final List<Map<String, dynamic>> items = [];
  String? pay, son4;
  int? taksit;
  String cat = 'diger';
  String? sub;
  final List<String> warns = [];
  Map<String, dynamic> toJson() => {
        'store': store, 'date': date, 'total': total, 'kdvTotal': kdvTotal, 'kdv': kdv, 'items': items, //
        'pay': pay, 'son4': son4, 'taksit': taksit, 'cat': cat, 'sub': sub, 'warns': warns,
      };
}

List<FisLine> fisLines(List<Tok> toks) => [
      for (final r in rows(toks))
        () {
          final t = r.map((e) => e.t).join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
          return FisLine(t, fold(t));
        }()
    ];

/// OCR yönünü seçmek için puan: tutar sayısı + fiş anahtar sözcükleri.
int fisScore(List<Tok> toks) {
  var s = 0;
  for (final l in fisLines(toks)) {
    if (amtAtEnd(l.text) != null) s += 2;
    if (RegExp(r'TOPLAM|TOPKDV|KDV|TARIH|FIS NO|SAAT|KREDI|NAKIT').hasMatch(l.up)) s += 3;
    if (RegExp(r'\d{2}[./-]\d{2}[./-]\d{2,4}').hasMatch(l.up)) s += 3;
  }
  return s;
}

bool _isTotalKey(String up) =>
    RegExp(r'^(TOPLAM|TOP|GENEL TOPLAM)\b').hasMatch(up) && !RegExp(r'TOPLAM\s*(KDV|WORLDPUAN|PUAN|INDIRIM)|ARA TOPLAM').hasMatch(up);
bool _isKdvTotal(String up) => RegExp(r'^(TOPKDV|TOP KDV|TOPLAM KDV|KDV TOPLAM)\b').hasMatch(up) || RegExp(r'^KDV\s*[*+x]?\s*\d').hasMatch(up);
final _qty = RegExp(r'^\(?\d+([.,]\d+)?\)?\s*(AD|ADET|KG|GR|G|LT|L|PK|PAKET)\b.*\s[X×]\s', caseSensitive: false);
const _nonItem = [
  'ARA TOPLAM',
  'TOPLAM',
  'TOPKDV',
  'KDV',
  'NAKIT',
  'KREDI',
  'KART',
  'EFT',
  'POS',
  'TUTAR',
  'PARA USTU',
  'ISLEM',
  'SATIS',
  'MATRAH',
  'ODENECEK',
  'BANKA',
  'WORLDPUAN',
  'BONUS',
  'PUAN',
  'KASIYER',
  'ONAY',
  'REF',
  'TARIH',
  'SAAT',
  'FIS NO',
  'Z NO',
  'EKU',
  'MERSIS'
];

FisResult parseFis(List<Tok> toks, {Map learnedItems = const {}, Map learnedStores = const {}}) {
  final ls = fisLines(toks);
  final r = FisResult();
  if (ls.isEmpty) {
    r.warns.add('Fişte yazı bulunamadı.');
    return r;
  }
  final all = ls.map((l) => l.up).join('\n');

  // ---- tarih ----
  var dateIdx = -1;
  for (var i = 0; i < ls.length && r.date == null; i++) {
    final m = RegExp(r'(\d{1,2})\s*[./-]\s*(\d{1,2})\s*[./-]\s*(20\d{2})').firstMatch(ls[i].up);
    if (m != null) {
      final d = int.parse(m.group(1)!), mo = int.parse(m.group(2)!), y = int.parse(m.group(3)!);
      if (d >= 1 && d <= 31 && mo >= 1 && mo <= 12) {
        r.date = '$y-${mo.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
        dateIdx = i;
      }
    }
  }

  // ---- mağaza ----
  final headEnd = dateIdx > 0 ? dateIdx : (ls.length < 8 ? ls.length : 8);
  final header = ls.take(headEnd).toList();
  for (final e in _chains.entries) {
    final re = RegExp('(^|[^A-Z0-9])${RegExp.escape(e.key.trim())}${e.key.endsWith(' ') ? r'([^A-Z0-9]|$)' : ''}');
    final key = e.key.trim();
    final hit = header.take(3).any((l) =>
        re.hasMatch(l.up) || (!key.contains(' ') && key.length >= 5 && l.up.split(RegExp(r'[^A-Z0-9]+')).any((w) => w.length >= 5 && _lev(w, key) <= 1)));
    if (hit) {
      r.store = e.value[0];
      r.cat = e.value[1];
      if (e.value[2].isNotEmpty) r.sub = e.value[2];
      break;
    }
  }
  if (r.store == null) {
    for (final l in header) {
      if (_skipHeader.any((s) => l.up.contains(s))) continue;
      if (RegExp(r'MAH|CAD|SOK|SK\.|NO:|V\.?D|VDM|TEL|/').hasMatch(l.up)) continue;
      final words = l.text.split(' ').where((w) => !_companyWords.contains(fold(w).replaceAll(RegExp(r'[,]'), ''))).toList();
      final letters = words.join(' ').replaceAll(RegExp(r'[^A-Za-zÇĞİÖŞÜçğıöşü ]'), '').trim();
      if (letters.length >= 3) {
        r.store = titleTr(words.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim());
        break;
      }
    }
  }
  r.storeKey = r.store == null ? null : normKey(r.store!);
  final ls0 = r.storeKey == null ? null : learnedStores[r.storeKey];
  if (ls0 is Map) {
    r.cat = (ls0['cat'] ?? r.cat).toString();
    r.sub = ls0['sub']?.toString();
  }

  // ---- kalemler ----
  final start = dateIdx >= 0 ? dateIdx + 1 : 0;
  var discount = false;
  final markers = <String, Map<String, dynamic>>{}; // "(1)" -> kalem
  String? prevText;
  var end = ls.length;
  for (var i = start; i < ls.length; i++) {
    final l = ls[i];
    final up = l.up;
    if (_isTotalKey(up) || _isKdvTotal(up)) {
      end = i;
      break;
    }
    if (RegExp(r'INDIRIM').hasMatch(up) && amtAtEnd(l.text) == null) {
      discount = true;
      prevText = null;
      continue;
    }
    final a = amtAtEnd(l.text);
    if (a == null) {
      prevText = l.text;
      continue;
    }
    if (_qty.hasMatch(up) || RegExp(r'TL\s*/\s*(AD|KG)').hasMatch(up)) continue;
    if (RegExp(r'^ARA TOPLAM|^ARATOPLAM').hasMatch(up)) continue;
    if (_nonItem.any((k) => up.startsWith(k))) continue;
    // ad ve KDV oranı
    var name = a.rest;
    int? rate;
    final rm = RegExp(r'\s[%&](\d{1,2})\s*$|\s[%&]\s*(\d{1,2})\s*$').firstMatch(name);
    if (rm != null) {
      rate = int.parse(rm.group(1) ?? rm.group(2)!);
      name = name.substring(0, rm.start);
    } else {
      final r2 = RegExp(r'\s8?(20|10|01|1|0|00)\s*$').firstMatch(name); // OCR "%" -> "8"
      if (r2 != null && name.trim().split(' ').length > 1) {
        rate = int.parse(r2.group(1)!);
        name = name.substring(0, r2.start);
      }
    }
    final mk = RegExp(r'^\((\d+)\)\s*').firstMatch(name);
    final marker = mk?.group(1);
    if (mk != null) name = name.substring(mk.end);
    name = name.replaceAll(RegExp(r'^\d{8,14}\s*'), '').trim();
    if (name.isEmpty && prevText != null && amtAtEnd(prevText) == null) name = prevText.replaceAll(RegExp(r'^\(\d+\)\s*'), '').trim();
    prevText = null;
    final neg = a.v < 0 || discount;
    final v = a.v.abs();
    if (neg) {
      // indirimi kalemine bağla: önce (n) işareti, sonra ad benzerliği
      Map<String, dynamic>? it = marker != null ? markers[marker] : null;
      if (it == null && name.isNotEmpty) {
        final nk = normKey(name);
        for (final x in r.items) {
          final xk = normKey(x['n'] as String);
          final p = nk.length < xk.length ? nk.length : xk.length;
          if (p >= 6 && nk.substring(0, p) == xk.substring(0, p)) {
            it = x;
            break;
          }
        }
      }
      if (it != null) {
        it['p'] = ((it['p'] as double) - v).clamp(0, double.infinity).toDouble();
        it['ind'] = ((it['ind'] as double?) ?? 0) + v;
      } else {
        r.items.add({'n': name.isEmpty ? 'İndirim' : 'İndirim: ${titleTr(name)}', 'p': -v, 'c': 'diger', 'disc': true});
      }
      continue;
    }
    if (name.replaceAll(RegExp(r'[^A-Za-zÇĞİÖŞÜçğıöşü]'), '').length < 2) continue;
    final it = <String, dynamic>{'n': titleTr(name), 'p': v, 'rate': rate};
    r.items.add(it);
    if (marker != null) markers[marker] = it;
  }
  r.items.removeWhere((x) => x['disc'] == true && (x['p'] as double) == 0);

  // ---- toplamlar ----
  for (var i = end; i < ls.length; i++) {
    final up = ls[i].up;
    final a = amtAtEnd(ls[i].text);
    if (a == null) continue;
    if (r.kdvTotal == null && _isKdvTotal(up)) r.kdvTotal = a.v.abs();
    if (r.total == null && _isTotalKey(up)) r.total = a.v.abs();
  }
  if (r.total == null) {
    for (final l in ls) {
      if (RegExp(r'ODENECEK|KDV DAHIL TUTAR|GENEL TOPLAM|ISLEM TUTARI').hasMatch(l.up)) {
        final a = amtAtEnd(l.text);
        if (a != null) {
          r.total = a.v.abs();
          break;
        }
      }
    }
  }
  final itemsSum = r.items.fold(0.0, (s, x) => s + (x['p'] as double));
  if (r.total == null && itemsSum > 0) {
    r.total = (itemsSum * 100).roundToDouble() / 100;
    r.warns.add('Toplam satırı okunamadı; ürünler toplandı.');
  }
  if (r.total != null && r.items.isNotEmpty && (itemsSum - r.total!).abs() > 0.05) {
    r.warns.add(
        'Ürünlerin toplamı (${itemsSum.toStringAsFixed(2)}) fiş toplamıyla (${r.total!.toStringAsFixed(2)}) tutmuyor; eksik ya da yanlış okunan satır olabilir.');
  }

  // ---- KDV dökümü ----
  for (final l in ls) {
    final m = RegExp(r'^[%&]\s*(\d{1,2})\b(.*)$').firstMatch(l.up);
    if (m == null) continue;
    final rate = int.parse(m.group(1)!);
    if (rate == 0) continue;
    final nums = RegExp(r'(\d{1,3}(?:[.,]\d{3})+|\d+)[.,](\d{2})')
        .allMatches(m.group(2)!)
        .map((x) => double.parse('${x.group(1)!.replaceAll(RegExp(r'[.,]'), '')}.${x.group(2)}'))
        .toList();
    for (final dahil in nums) {
      final exp = dahil * rate / (100 + rate);
      final k = nums.where((x) => x != dahil && (x - exp).abs() <= exp * 0.03 + 0.02).toList();
      if (k.isNotEmpty) {
        r.kdv['$rate'] = (r.kdv['$rate'] ?? 0) + k.first;
        break;
      }
    }
  }
  if (r.kdv.isEmpty && (r.kdvTotal ?? 0) > 0) {
    // döküm yoksa: kalemlerin oranlarından hesapla, toplam KDV'ye ölçekle
    final byRate = <int, double>{};
    for (final x in r.items) {
      final rt = x['rate'] as int?;
      if (rt != null && rt > 0) byRate[rt] = (byRate[rt] ?? 0) + (x['p'] as double);
    }
    if (byRate.isNotEmpty) {
      final calc = {for (final e in byRate.entries) e.key: e.value * e.key / (100 + e.key)};
      final cs = calc.values.fold(0.0, (a, b) => a + b);
      for (final e in calc.entries) {
        r.kdv['${e.key}'] = ((cs > 0 ? e.value / cs * r.kdvTotal! : 0) * 100).roundToDouble() / 100;
      }
    }
  }
  r.kdv.removeWhere((k, v) => !['1', '10', '20'].contains(k) || v <= 0);

  // ---- ödeme ----
  final s4 = RegExp(r'\*{3,}[\s*]*(\d{4})\b|\d{6}\s*\*{4,}\s*(\d{4})\b').firstMatch(all);
  if (s4 != null) r.son4 = s4.group(1) ?? s4.group(2);
  if (RegExp(r'KREDI KART|BANKA\s*/?\s*KREDI|EFT-?POS|TEK POS|MASTERCARD|VISA|TROY|AMEX|KARTLI').hasMatch(all) || r.son4 != null) {
    r.pay = 'kart';
  } else if (RegExp(r'\bNAKIT\b').hasMatch(all)) {
    r.pay = 'nakit';
  }
  final tk = RegExp(r'TAKSIT\s*SAYISI\s*[:=]?\s*(\d{1,2})|(\d{1,2})\s*TAKSIT\b(?!\s*SAY)').firstMatch(all);
  if (tk != null) {
    final n = int.parse(tk.group(1) ?? tk.group(2)!);
    final before = tk.start > 3 ? all.substring(tk.start - 4, tk.start) : '';
    if (n > 1 && n <= 36 && !before.contains('EK')) r.taksit = n;
  }

  // ---- kategori ----
  final itemFallback = r.cat == 'market' && r.sub != null ? r.sub! : 'diger';
  for (final x in r.items) {
    if (x['disc'] == true) continue;
    x['c'] = guessItem(x['n'] as String, learned: learnedItems, fallback: itemFallback);
  }
  if (ls0 is! Map && !_chains.values.any((v) => v[0] == r.store)) {
    final names = r.items.map((x) => fold(x['n'] as String)).join(' ');
    if (RegExp(r'\bKITAP|DERGI|ROMAN').hasMatch(names) || RegExp(r'YAYIN|KITAP|KIRTASIYE').hasMatch(header.map((l) => l.up).join(' '))) {
      r.cat = 'hobi';
      r.sub = 'diger';
    } else if (RegExp(r'BENZIN|MOTORIN|DIZEL|LPG|AKARYAKIT|KURSUNSUZ').hasMatch(all)) {
      r.cat = 'arac';
      r.sub = 'yakit';
    } else if (RegExp(r'ECZA').hasMatch(all)) {
      r.cat = 'saglik';
    } else if (RegExp(r'CAFE|KAFE|RESTORAN|LOKANTA|BURGER|PIZZA|DONER|KEBAP|PASTANE|BUFE').hasMatch(header.map((l) => l.up).join(' '))) {
      r.cat = 'yeme';
    } else if (r.items.where((x) => x['c'] != 'diger').length >= 2) {
      r.cat = 'market';
    }
  }
  return r;
}

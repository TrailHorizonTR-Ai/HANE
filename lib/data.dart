// Kayıtlar ve bilgisayardaki veri dosyası.
// Dosya biçimi önceki (tarayıcı) sürümle aynıdır: {app:'butcem', v:1, at:<ms>, items:{id:{...}}}
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'net.dart';

import 'util.dart';

class Cat {
  final String k, n;
  final String c;
  const Cat(this.k, this.n, this.c);
}

const cats = [
  Cat('market', 'Market', '#12a150'),
  Cat('fatura', 'Faturalar', '#f5a524'),
  Cat('hobi', 'Hobi', '#2f6fed'),
  Cat('yeme', 'Yeme-içme', '#e5484d'),
  Cat('ulasim', 'Ulaşım', '#00a3b4'),
  Cat('arac', 'Araç', '#4a6fa5'),
  Cat('saglik', 'Sağlık', '#e5489b'),
  Cat('giyim', 'Giyim', '#7c5cfc'),
  Cat('eglence', 'Eğlence', '#ff7a1a'),
  Cat('ev', 'Ev', '#8a5a2b'),
  Cat('diger', 'Diğer', '#8a8f98'),
];
const fats = [
  Cat('elektrik', 'Elektrik', '#f5a524'),
  Cat('su', 'Su', '#2f6fed'),
  Cat('dogalgaz', 'Doğalgaz', '#e5484d'),
  Cat('internet', 'İnternet', '#00a3b4'),
  Cat('telefon', 'Telefon', '#7c5cfc'),
  Cat('aidat', 'Aidat', '#8a5a2b'),
  Cat('kira', 'Kira', '#3d4350'),
  Cat('dijital', 'Dijital platformlar', '#e5489b'),
  Cat('abonelik', 'Abonelikler', '#12a150'),
  Cat('diger', 'Diğer', '#8a8f98'),
];
const msubs = [
  Cat('meyve', 'Meyve-sebze', '#12a150'),
  Cat('et', 'Et, tavuk, balık', '#e5484d'),
  Cat('sut', 'Süt ve kahvaltılık', '#f5a524'),
  Cat('temel', 'Temel gıda', '#8a5a2b'),
  Cat('firin', 'Ekmek ve fırın', '#ff7a1a'),
  Cat('atistirmalik', 'Atıştırmalık', '#e5489b'),
  Cat('icecek', 'İçecek', '#00a3b4'),
  Cat('temizlik', 'Temizlik', '#2f6fed'),
  Cat('bakim', 'Kişisel bakım', '#7c5cfc'),
  Cat('bebek', 'Bebek', '#5fc4e8'),
  Cat('evcil', 'Evcil hayvan', '#6b8e23'),
  Cat('diger', 'Diğer', '#8a8f98'),
];
const aracSubs = [
  Cat('yakit', 'Yakıt', '#e5484d'),
  Cat('bakim', 'Bakım ve servis', '#2f6fed'),
  Cat('lastik', 'Lastik', '#3d4350'),
  Cat('hgs', 'HGS / OGS, köprü ve otoyol', '#00a3b4'),
  Cat('otopark', 'Otopark', '#7c5cfc'),
  Cat('sigorta', 'Trafik sigortası ve kasko', '#12a150'),
  Cat('vergi', 'MTV ve vergiler', '#f5a524'),
  Cat('muayene', 'Muayene', '#8a5a2b'),
  Cat('yikama', 'Yıkama ve bakım ürünleri', '#5fc4e8'),
  Cat('ceza', 'Trafik cezası', '#e5489b'),
  Cat('diger', 'Diğer', '#8a8f98'),
];
const hobiSubs = [
  Cat('spor', 'Spor yarışları (kayıt ücretleri)', '#e5484d'),
  Cat('terzilik', 'Terzilik', '#7c5cfc'),
  Cat('diger', 'Diğer hobiler', '#2f6fed'),
];
final catMap = {for (final c in cats) c.k: c};
final hobiMap = {for (final c in hobiSubs) c.k: c};
final aracMap = {for (final c in aracSubs) c.k: c};

/// Kategorinin alt türleri (fatura, araç); yoksa null.
List<Cat>? subsFor(String cat) => cat == 'fatura'
    ? fats
    : cat == 'arac'
        ? aracSubs
        : cat == 'hobi'
            ? hobiSubs
            : null;

Cat? subOf(Map x) {
  final m = x['cat'] == 'fatura'
      ? fatMap
      : x['cat'] == 'arac'
          ? aracMap
          : x['cat'] == 'hobi'
              ? hobiMap
              : null;
  if (m == null) return null;
  return m[x['sub'] ?? 'diger'] ?? m['diger'];
}

final fatMap = {for (final c in fats) c.k: c};
final msMap = {for (final c in msubs) c.k: c};
Cat catOf(Object? k) => catMap[k] ?? catMap['diger']!;
const kdvRates = ['1', '10', '20'];

double kdvSum(Map<String, dynamic> x) {
  final k = x['kdv'];
  if (k is! Map) return 0;
  return kdvRates.fold(0.0, (a, r) => a + d(k[r]));
}

typedef Item = Map<String, dynamic>;

Item deepCopy(Item o) => (jsonDecode(jsonEncode(o)) as Map).cast<String, dynamic>();

class Store extends ChangeNotifier {
  Map<String, Item> items = {};
  bool ready = false;
  String appDir = '';
  String dataDir = '';
  bool customDir = false;
  bool bannerHidden = false;
  String? error;
  DateTime? lastSave;
  Timer? _t;
  static const fileName = 'butcem-veriler.json';

  String get dataFile => '$dataDir${Platform.pathSeparator}$fileName';
  String get _cfgFile => '$appDir${Platform.pathSeparator}ayarlar.json';

  /// Yerel değişiklik bildirimi (eşitleme için): kayıt kimliği.
  void Function(String id)? onLocalChange;

  Future<void> init() async {
    if (kIsWeb) {
      appDir = '';
      dataDir = 'Bu tarayıcı';
      customDir = true;
      bannerHidden = true;
      try {
        final t = Kv.get('hane-veri');
        if (t != null && t.isNotEmpty) items = _parse(t) ?? {};
      } catch (e) {
        error = 'Kayıtlar okunamadı: $e';
      }
      ready = true;
      notifyListeners();
      return;
    }
    final base = Platform.environment['APPDATA'] ?? Platform.environment['HOME'] ?? Directory.current.path;
    appDir = '$base${Platform.pathSeparator}Butcem';
    await Directory(appDir).create(recursive: true);
    Kv.appDir = appDir;
    Map cfg = {};
    try {
      final f = File(_cfgFile);
      if (await f.exists()) cfg = jsonDecode(await f.readAsString()) as Map;
    } catch (_) {}
    final cd = cfg['dataDir'];
    bannerHidden = cfg['bannerHidden'] == true;
    // Program "Bütçem\program" klasöründen çalışıyorsa yanındaki "Bütçem\veriler" klasörü varsayılandır.
    String? beside;
    try {
      final exeDir = File(Platform.resolvedExecutable).parent;
      final v = Directory('${exeDir.parent.path}${Platform.pathSeparator}veriler');
      if (await v.exists()) beside = v.path;
    } catch (_) {}
    if (cd is String && cd.isNotEmpty && await Directory(cd).exists()) {
      dataDir = cd;
      customDir = true;
    } else if (beside != null) {
      dataDir = beside;
      customDir = true;
    } else {
      dataDir = '$appDir${Platform.pathSeparator}veriler';
      await Directory(dataDir).create(recursive: true);
    }
    try {
      final j = await _read(dataDir);
      if (j != null) items = j;
    } catch (e) {
      error = 'Veri dosyası okunamadı: $e';
    }
    ready = true;
    notifyListeners();
  }

  Future<Map<String, Item>?> _read(String dir) async {
    final f = File('$dir${Platform.pathSeparator}$fileName');
    if (!await f.exists()) return null;
    return _parse(await f.readAsString());
  }

  Map<String, Item>? _parse(String t) {
    if (t.trim().isEmpty) return null;
    final j = jsonDecode(t);
    final it = j is Map && j['items'] is Map ? j['items'] as Map : null;
    if (it == null) return null;
    final out = <String, Item>{};
    it.forEach((k, v) {
      if (v is Map) out[k.toString()] = v.cast<String, dynamic>();
    });
    return out;
  }

  Future<void> _saveCfg() async {
    try {
      await File(_cfgFile).writeAsString(jsonEncode({
        'dataDir': customDir ? dataDir : '',
        'bannerHidden': bannerHidden,
      }));
    } catch (_) {}
  }

  void hideBanner() {
    bannerHidden = true;
    _saveCfg();
    notifyListeners();
  }

  /// Seçilen klasördeki verilerle birleştirip oraya geçer.
  Future<String> useFolder(String dir) async {
    final fi = await _read(dir);
    final n = fi?.length ?? 0;
    if (fi != null) items = {...fi, ...items};
    dataDir = dir;
    customDir = true;
    bannerHidden = true;
    await _saveCfg();
    await _write();
    notifyListeners();
    return n > 0 ? 'Klasördeki $n kayıt mevcut kayıtlarla birleştirildi.' : 'Veriler artık bu klasöre yazılıyor.';
  }

  // ---- kayıt işlemleri ----
  List<Item> all(String kind) => items.values.where((x) => x['kind'] == kind).toList();

  Item get settings => items['settings'] ?? {'id': 'settings', 'kind': 'set', 'budgets': <String, dynamic>{}};

  void put(Item o) {
    o['id'] ??= uid();
    o['ts'] ??= DateTime.now().millisecondsSinceEpoch;
    items[o['id'] as String] = deepCopy(o);
    notifyListeners();
    _schedule();
    onLocalChange?.call(o['id'] as String);
  }

  // ---- harcama + kart bağlantısı ----
  /// Harcamayı kaydeder; kartla ödendiyse o karta taksit olarak (tek çekim = 1 taksit) ekler.
  void saveExpense(Item o) {
    o['id'] ??= uid();
    final id = o['id'] as String;
    _learn(o);
    _unlinkCards(id);
    if (o['pay'] == 'kart' && items[o['card']] != null) {
      final cd = deepCopy(items[o['card']]!);
      final n = (o['taksit'] is num && (o['taksit'] as num) >= 1) ? (o['taksit'] as num).toInt() : 1;
      final amt = d(o['amount']);
      cd['inst'] = [
        ...((cd['inst'] as List?) ?? const []),
        {
          'id': 'x-$id',
          'exp': id,
          'desc': expTitle(o),
          'monthly': (amt / n * 100).round() / 100,
          'total': n,
          'start': ym(pd(o['date'] as String)),
        }
      ];
      put(cd);
    } else {
      o.remove('card');
      o.remove('taksit');
    }
    put(o);
  }

  /// Fiş taramadan gelen ipuçlarını hatırlar: mağaza -> kategori, kart son 4 hane -> kart, ürün -> tür.
  void _learn(Item o) {
    final sk = o.remove('_storeKey');
    final s4 = o.remove('_son4');
    o.remove('_ocr');
    o.remove('_warns');
    final s = deepCopy(settings);
    var changed = false;
    if (sk is String && sk.isNotEmpty) {
      final m = Map<String, dynamic>.from((s['fisMagaza'] as Map?) ?? {});
      m[sk] = {'cat': o['cat'], if (o['sub'] != null) 'sub': o['sub']};
      s['fisMagaza'] = m;
      changed = true;
    }
    if (s4 is String && s4.length == 4 && o['pay'] == 'kart' && o['card'] != null) {
      final m = Map<String, dynamic>.from((s['kartSon4'] as Map?) ?? {});
      m[s4] = o['card'];
      s['kartSon4'] = m;
      changed = true;
    }
    final its = o['items'];
    if (o['cat'] == 'market' && its is List && its.isNotEmpty) {
      final m = Map<String, dynamic>.from((s['urunTurler'] as Map?) ?? {});
      for (final i in its) {
        if (i is Map && (i['n'] ?? '').toString().trim().isNotEmpty && i['c'] != null && (i['p'] is num) && (i['p'] as num) > 0) {
          m[normKeyTr(i['n'].toString())] = i['c'];
        }
      }
      s['urunTurler'] = m;
      changed = true;
    }
    if (changed) put(s);
  }

  /// Kart son 4 hanesinden kart (kartta kayıtlı ya da daha önce öğrenilmiş).
  String? cardBySon4(String? s4) {
    if (s4 == null) return null;
    for (final c in all('card')) {
      if ((c['son4'] ?? '').toString() == s4) return c['id'] as String;
    }
    final m = settings['kartSon4'];
    final id = m is Map ? m[s4] : null;
    return id is String && items[id] != null ? id : null;
  }

  void deleteExpense(String id) {
    _unlinkCards(id);
    del(id);
  }

  void _unlinkCards(String expId) {
    for (final cd in all('card')) {
      final ins = (cd['inst'] as List?) ?? const [];
      if (ins.any((i) => i is Map && i['exp'] == expId)) {
        put(deepCopy(cd)
          ..['inst'] = [
            for (final i in ins)
              if (!(i is Map && i['exp'] == expId)) i
          ]);
      }
    }
  }

  void del(String id) {
    items.remove(id);
    notifyListeners();
    _schedule();
    onLocalChange?.call(id);
  }

  /// Sunucudan gelen değişiklikleri uygular (null = silindi). Eşitlemeye geri bildirilmez.
  void applyRemote(Map<String, Item?> changes) {
    if (changes.isEmpty) return;
    changes.forEach((id, v) {
      if (v == null) {
        items.remove(id);
      } else {
        items[id] = v;
      }
    });
    notifyListeners();
    _schedule();
  }

  /// Tüm yerel kayıtları değiştirir (haneye katılırken "bu cihazdakileri kullanma").
  void replaceAll(Map<String, Item> next) {
    items = next;
    notifyListeners();
    _schedule();
  }

  void _schedule() {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 400), _write);
  }

  String exportText() => const JsonEncoder.withIndent(' ').convert({'app': 'butcem', 'v': 1, 'at': DateTime.now().millisecondsSinceEpoch, 'items': items});

  Future<void> _write() async {
    final txt = exportText();
    if (kIsWeb) {
      try {
        Kv.set('hane-veri', txt);
        lastSave = DateTime.now();
        error = null;
      } catch (e) {
        error = 'Kayıt yapılamadı: $e';
      }
      notifyListeners();
      return;
    }
    try {
      final dir = Directory(dataDir);
      await dir.create(recursive: true);
      final tmp = File('$dataFile.tmp');
      await tmp.writeAsString(txt, flush: true);
      final f = File(dataFile);
      if (await f.exists()) await f.delete();
      await tmp.rename(dataFile);
      final bd = Directory('$dataDir${Platform.pathSeparator}yedekler');
      await bd.create(recursive: true);
      await File('${bd.path}${Platform.pathSeparator}butcem-${ymd(DateTime.now())}.json').writeAsString(txt, flush: true);
      final re = RegExp(r'^butcem-\d{4}-\d{2}-\d{2}\.json$');
      final names = <String>[];
      await for (final e in bd.list()) {
        final n = e.path.split(RegExp(r'[\\/]')).last;
        if (e is File && re.hasMatch(n)) names.add(n);
      }
      names.sort();
      for (final n in names.take(names.length > 90 ? names.length - 90 : 0)) {
        try {
          await File('${bd.path}${Platform.pathSeparator}$n').delete();
        } catch (_) {}
      }
      lastSave = DateTime.now();
      if (error != null) error = null;
      notifyListeners();
    } catch (e) {
      error = 'Kayıt yapılamadı: $e';
      notifyListeners();
    }
  }

  Future<void> flush() async {
    if (_t?.isActive ?? false) {
      _t!.cancel();
      await _write();
    }
  }

  /// Yedek metnini yükler; yüklenen kayıt sayısını döner (geçersizse -1).
  int importText(String txt) {
    Object? j;
    try {
      j = jsonDecode(txt);
    } catch (_) {
      return -1;
    }
    final it = j is Map && j['items'] is Map ? j['items'] as Map : j;
    if (it is! Map || it.isEmpty || !it.values.every((x) => x is Map && x['kind'] != null)) return -1;
    var n = 0;
    for (final x in it.values) {
      final m = (x as Map).cast<String, dynamic>();
      if (['exp', 'card', 'loan', 'set', 'bordro'].contains(m['kind']) && m['id'] != null) {
        items[m['id'].toString()] = m;
        onLocalChange?.call(m['id'].toString());
        n++;
      }
    }
    notifyListeners();
    _schedule();
    return n;
  }
}

/// Harcamanın kısa adı (kart taksidinde görünür).
String expTitle(Map x) {
  final c = catOf(x['cat']);
  final sub = subOf(x);
  final store = (x['store'] ?? '').toString().trim();
  final note = (x['note'] ?? '').toString().trim();
  final name = store.isNotEmpty ? store : (note.isNotEmpty ? note : (sub?.n ?? c.n));
  return name == c.n || name == sub?.n ? name : '$name (${(sub?.n ?? c.n).toLowerCase()})';
}

const payNames = {'nakit': 'Nakit', 'kart': 'Kart'};

/// bordro.dart / fis.dart normKey ile aynı (ürün adı anahtarı).
String normKeyTr(String s) {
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

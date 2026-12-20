// Ekleme / düzenleme pencereleri.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'bordro.dart';
import 'calc.dart';
import 'data.dart';
import 'fis.dart';
import 'ocr.dart';
import 'pdf.dart';
import 'report.dart';
import 'util.dart';
import 'web/webapi.dart' as webapi;
import 'widgets.dart';
import 'win.dart' as win;

Future<void> openSheet(BuildContext context, String title, Widget Function(BuildContext) body) {
  Widget head(BuildContext c, Pal p, {bool sheet = false}) => Padding(
        padding: EdgeInsets.fromLTRB(sheet ? 20 : 24, sheet ? 0 : 18, 14, 8),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.4))),
          IconButton(
            tooltip: 'Kapat',
            onPressed: () => Navigator.of(c).pop(),
            style: IconButton.styleFrom(backgroundColor: p.card, minimumSize: const Size(42, 42)),
            icon: const Icon(Icons.close_rounded, size: 22),
          ),
        ]),
      );
  // Telefonda alttan açılan sayfa, bilgisayarda ortada pencere.
  if (MediaQuery.of(context).size.width < 600) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) {
        final p = Pal.of(c);
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.94),
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              head(c, p, sheet: true),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.of(c).padding.bottom),
                  child: body(c),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
  return showDialog(
    context: context,
    builder: (c) {
      final p = Pal.of(c);
      return Dialog(
        backgroundColor: p.surf,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 640, maxHeight: MediaQuery.of(c).size.height * 0.92),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            head(c, p),
            Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 4, 24, 24), child: body(c))),
          ]),
        ),
      );
    },
  );
}

InputDecoration deco(BuildContext c, {String? hint}) {
  final p = Pal.of(c);
  OutlineInputBorder b(Color col, [double w = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: col, width: w));
  return InputDecoration(
    hintText: hint,
    isDense: true,
    filled: true,
    fillColor: p.card,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: b(p.ln),
    enabledBorder: b(p.ln),
    focusedBorder: b(Theme.of(c).colorScheme.primary, 1.6),
    hintStyle: TextStyle(color: p.mut, fontWeight: FontWeight.w500),
  );
}

class Lbl extends StatelessWidget {
  final String label;
  final String? hint;
  final Widget child;
  const Lbl(this.label, this.child, {super.key, this.hint});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(TextSpan(text: label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14), children: [
            if (hint != null) TextSpan(text: '  $hint', style: TextStyle(fontWeight: FontWeight.w400, fontSize: 13, color: Pal.of(c).mut)),
          ])),
          const SizedBox(height: 6),
          child,
        ]),
      );
}

Widget tf(BuildContext c, TextEditingController ctl,
        {String? hint, bool numeric = false, bool integer = false, bool autofocus = false, ValueChanged<String>? onChanged, int maxLines = 1}) =>
    TextField(
      controller: ctl,
      autofocus: autofocus,
      maxLines: maxLines,
      onChanged: onChanged,
      keyboardType: numeric || integer ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      inputFormatters: integer ? [FilteringTextInputFormatter.digitsOnly] : null,
      decoration: deco(c, hint: hint),
    );

Widget dd(BuildContext c, String value, List<Cat> opts, ValueChanged<String> on) => DropdownButtonFormField<String>(
      value: opts.any((o) => o.k == value) ? value : opts.last.k,
      isExpanded: true,
      decoration: deco(c),
      borderRadius: BorderRadius.circular(10),
      items: [for (final o in opts) DropdownMenuItem(value: o.k, child: Text(o.n, overflow: TextOverflow.ellipsis))],
      onChanged: (v) => v == null ? null : on(v),
    );

Widget row2(List<Widget> ch) => LayoutBuilder(
      builder: (c, cs) => cs.maxWidth < 420
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: ch)
          : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < ch.length; i++) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: ch[i])]
            ]),
    );

class DateField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const DateField(this.value, this.onChanged, {super.key});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    final x = pd(value);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final r = await showDatePicker(
          context: c,
          initialDate: x,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
          locale: const Locale('tr', 'TR'),
        );
        if (r != null) onChanged(ymd(r));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(border: Border.all(color: p.ln, width: 1.5), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Expanded(child: Text('${x.day} ${ay[x.month - 1]} ${x.year}')),
          Icon(Icons.calendar_month, size: 20, color: p.mut),
        ]),
      ),
    );
  }
}

/// İki adımlı silme düğmesi.
class DelBtn extends StatefulWidget {
  final VoidCallback onDel;
  const DelBtn(this.onDel, {super.key});
  @override
  State<DelBtn> createState() => _DelBtnState();
}

class _DelBtnState extends State<DelBtn> {
  bool armed = false;
  @override
  Widget build(BuildContext c) => Btn(armed ? 'Emin misin? Sil' : 'Sil', () {
        if (armed) {
          widget.onDel();
          Navigator.of(c).pop();
        } else {
          setState(() => armed = true);
        }
      }, danger: true);
}

Widget actions(BuildContext c, {Widget? del, required VoidCallback onSave, String saveText = 'Kaydet'}) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(children: [
        if (del != null) del,
        const Spacer(),
        SizedBox(width: 220, child: Btn(saveText, onSave, primary: true)),
      ]),
    );

Widget hintText(BuildContext c, String t) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(t, style: TextStyle(fontSize: 14, color: Pal.of(c).mut)));

// ---------------- ödeme yöntemi ----------------
class PayState {
  String pay; // nakit | kart
  String? card;
  final TextEditingController n;
  final String? son4;
  PayState(Map x, Store st)
      : pay = x['pay'] == 'kart' ? 'kart' : 'nakit',
        son4 = x['_son4'] as String?,
        card = (x['card'] as String?) ?? st.cardBySon4(x['_son4'] as String?),
        n = TextEditingController(text: x['taksit'] is num && (x['taksit'] as num) > 1 ? '${x['taksit']}' : '') {
    if (card != null && st.items[card] == null) card = null;
  }
  int get taksit => (int.tryParse(n.text) ?? 1).clamp(1, 36);

  /// Kayda yazar; geçersizse hata metni döner.
  String? apply(Item o) {
    o['pay'] = pay;
    if (pay == 'kart') {
      if (card == null) return 'Hangi kartla ödediğini seç.';
      o['card'] = card;
      o['taksit'] = taksit;
    } else {
      o.remove('card');
      o.remove('taksit');
    }
    return null;
  }
}

Widget payFields(BuildContext c, Store st, PayState ps, VoidCallback changed, double amount) {
  final p = Pal.of(c);
  final cards = st.all('card')..sort((a, b) => ((a['ts'] ?? 0) as num).compareTo((b['ts'] ?? 0) as num));
  if (ps.pay == 'kart' && ps.card == null && cards.isNotEmpty) ps.card = cards.first['id'] as String;
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
    decoration: BoxDecoration(border: Border.all(color: p.ln, width: 1.5), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Nasıl ödedin?', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'nakit', label: Text('Nakit / banka kartı'), icon: Icon(Icons.payments_outlined)),
            ButtonSegment(value: 'kart', label: Text('Kredi kartı'), icon: Icon(Icons.credit_card)),
          ],
          selected: {ps.pay},
          onSelectionChanged: (v) {
            ps.pay = v.first;
            changed();
          },
        ),
      ),
      const SizedBox(height: 10),
      if (ps.pay == 'kart' && cards.isEmpty) hintText(c, 'Henüz kart eklemedin. Önce Kartlar sayfasından kartını ekle.'),
      if (ps.pay == 'kart' && ps.son4 != null && cards.isNotEmpty)
        hintText(
            c,
            st.cardBySon4(ps.son4) != null
                ? 'Fişteki kart (**** ${ps.son4}) tanındı.'
                : 'Fişte kartın son 4 hanesi **** ${ps.son4}. Hangi kartın olduğunu seç; bir dahaki fişte kendiliğinden tanınır.'),
      if (ps.pay == 'kart' && cards.isNotEmpty) ...[
        row2([
          Lbl(
              'Kart',
              DropdownButtonFormField<String>(
                value: ps.card,
                isExpanded: true,
                decoration: deco(c),
                items: [
                  for (final k in cards)
                    DropdownMenuItem(
                        value: k['id'] as String,
                        child: Text([k['name'], k['bank']].where((e) => (e ?? '').toString().isNotEmpty).join(' · '), overflow: TextOverflow.ellipsis))
                ],
                onChanged: (v) {
                  ps.card = v;
                  changed();
                },
              )),
          Lbl('Taksit sayısı', tf(c, ps.n, hint: 'Tek çekim', integer: true, onChanged: (_) => changed()), hint: 'boş = tek çekim'),
        ]),
        hintText(
            c,
            ps.taksit > 1
                ? 'Karta ${ps.taksit} × ${tl(amount / ps.taksit)} taksit olarak eklenecek. Harcama bu ayın harcamalarına bir kez yazılır; kart taksiti olarak tekrar sayılmaz.'
                : 'Karta tek çekim olarak eklenecek ve bu ayki kart borcunda görünecek. Harcama bir kez sayılır.'),
      ],
    ]),
  );
}

Widget ocrBanner(BuildContext c, Map x) {
  if (x['_ocr'] != true) return const SizedBox.shrink();
  final w = (x['_warns'] as List?)?.cast<String>() ?? const [];
  return Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: (w.isEmpty ? cGreen : cAmber).withValues(alpha: .15), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(w.isEmpty ? 'Fişten okundu ✓' : 'Fişten okundu · kontrol et', style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 2),
      Text(
          'Tutarları, tarihi, kategoriyi ve ödeme şeklini fişle karşılaştır; yanlış olanı düzeltip kaydet. Düzelttiğin mağaza, ürün ve kart tercihleri hatırlanır.',
          style: TextStyle(color: Pal.of(c).mut, fontSize: 13)),
      for (final s in w) Text('• $s', style: const TextStyle(fontSize: 13)),
    ]),
  );
}

// ---------------- harcama ----------------
Future<void> expForm(BuildContext context, Store st, Item x) {
  final isNew = x['id'] == null;
  const names = {
    'fatura': ('Fatura ekle', 'Faturayı düzenle'),
    'arac': ('Araç harcaması ekle', 'Araç harcamasını düzenle'),
    'hobi': ('Hobi harcaması ekle', 'Hobi harcamasını düzenle')
  };
  final n = names[x['cat']] ?? ('Harcama ekle', 'Harcamayı düzenle');
  return openSheet(
    context,
    isNew ? n.$1 : n.$2,
    (c) => _ExpForm(st, x),
  );
}

class _ExpForm extends StatefulWidget {
  final Store st;
  final Item x;
  const _ExpForm(this.st, this.x);
  @override
  State<_ExpForm> createState() => _ExpFormState();
}

class _ExpFormState extends State<_ExpForm> {
  late final amount = TextEditingController(text: inNum(widget.x['amount']));
  late final note = TextEditingController(text: (widget.x['note'] ?? '') as String);
  late String cat = (widget.x['cat'] ?? 'diger') as String;
  late final subs0 = {
    'fatura': (widget.x['cat'] == 'fatura' ? widget.x['sub'] : null) ?? 'elektrik',
    'arac': (widget.x['cat'] == 'arac' ? widget.x['sub'] : null) ?? 'yakit',
    'hobi': (widget.x['cat'] == 'hobi' ? widget.x['sub'] : null) ?? 'diger',
  };
  late String date = (widget.x['date'] ?? ymd(DateTime.now())) as String;
  late final pay = PayState(widget.x, widget.st);
  late final litre = TextEditingController(text: inNum(widget.x['litre']));
  late final km = TextEditingController(text: widget.x['km'] is num ? '${(widget.x['km'] as num).round()}' : '');
  String? err;

  String get sub => subs0[cat]?.toString() ?? '';
  bool get yakit => cat == 'arac' && sub == 'yakit';

  void save() {
    final a = num_(amount.text);
    if (!(a > 0)) return setState(() => err = 'Tutar gir.');
    final o = deepCopy(widget.x)
      ..['kind'] = 'exp'
      ..['amount'] = a
      ..['cat'] = cat
      ..['date'] = date
      ..['note'] = note.text.trim();
    if (subsFor(cat) != null) {
      o['sub'] = sub;
    } else {
      o.remove('sub');
    }
    final l = num_(litre.text), k = num_(km.text);
    if (yakit && l > 0) {
      o['litre'] = l;
    } else {
      o.remove('litre');
    }
    if (cat == 'arac' && k > 0) {
      o['km'] = k;
    } else {
      o.remove('km');
    }
    final e = pay.apply(o);
    if (e != null) return setState(() => err = e);
    widget.st.saveExpense(o);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ocrBanner(c, widget.x),
        Lbl('Tutar (₺)', tf(c, amount, hint: '0,00', numeric: true, autofocus: true, onChanged: (_) => setState(() {}))),
        row2([
          Lbl('Kategori', dd(c, cat, cats, (v) => setState(() => cat = v))),
          if (subsFor(cat) != null) Lbl(cat == 'fatura' ? 'Fatura türü' : 'Gider türü', dd(c, sub, subsFor(cat)!, (v) => setState(() => subs0[cat] = v))),
        ]),
        if (cat == 'arac')
          row2([
            if (yakit) Lbl('Litre', tf(c, litre, hint: 'Örn. 42,5', numeric: true), hint: 'isteğe bağlı'),
            Lbl('Kilometre', tf(c, km, hint: 'Araç göstergesindeki km', integer: true), hint: 'isteğe bağlı'),
          ]),
        Lbl('Tarih', DateField(date, (v) => setState(() => date = v))),
        Lbl(
            'Açıklama',
            tf(c, note,
                hint: cat == 'fatura'
                    ? 'Örn. Kasım dönemi'
                    : cat == 'arac'
                        ? 'Örn. Shell, 30.000 km bakımı'
                        : cat == 'hobi'
                            ? (sub == 'spor'
                                ? 'Örn. İstanbul Maratonu kaydı'
                                : sub == 'terzilik'
                                    ? 'Örn. kumaş, dikiş makinesi bakımı'
                                    : 'Örn. resim malzemesi')
                            : 'Örn. sinema bileti'),
            hint: 'isteğe bağlı · rutin harcamaları tanımak için aynı adı kullan'),
        payFields(c, widget.st, pay, () => setState(() {}), num_(amount.text)),
        if (err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Small(err!, color: cRed)),
        actions(c, del: widget.x['id'] == null ? null : DelBtn(() => widget.st.deleteExpense(widget.x['id'] as String)), onSave: save),
      ]);
}

// ---------------- market fişi ----------------
Future<void> receiptForm(BuildContext context, Store st, Item x) =>
    openSheet(context, x['id'] != null ? 'Fişi düzenle' : 'Fiş ekle', (c) => _ReceiptForm(st, x));

class _It {
  final TextEditingController n, p;
  String c;
  _It(String name, double price, this.c)
      : n = TextEditingController(text: name),
        p = TextEditingController(text: price != 0 ? inNum(price) : '');
}

class _ReceiptForm extends StatefulWidget {
  final Store st;
  final Item x;
  const _ReceiptForm(this.st, this.x);
  @override
  State<_ReceiptForm> createState() => _ReceiptFormState();
}

class _ReceiptFormState extends State<_ReceiptForm> {
  late final store = TextEditingController(text: (widget.x['store'] ?? '') as String);
  late final amount = TextEditingController(text: inNum(widget.x['amount']));
  late final kdv = {for (final k in kdvRates) k: TextEditingController(text: widget.x['kdv'] is Map ? inNum((widget.x['kdv'] as Map)[k]) : '')};
  late String date = (widget.x['date'] ?? ymd(DateTime.now())) as String;
  late final pay = PayState(widget.x, widget.st);
  late final its = [
    for (final i in (widget.x['items'] as List? ?? const []).cast<Map>()) _It((i['n'] ?? '') as String, d(i['p']), (i['c'] ?? 'diger') as String)
  ];
  String? err;

  double get itemsSum => its.fold(0.0, (a, i) => a + num_(i.p.text));

  void save() {
    final items = [
      for (final i in its)
        if (i.n.text.trim().isNotEmpty || num_(i.p.text) != 0) {'n': i.n.text.trim().isEmpty ? 'Ürün' : i.n.text.trim(), 'p': num_(i.p.text), 'c': i.c}
    ];
    var a = num_(amount.text);
    if (!(a > 0)) a = items.fold(0.0, (s, i) => s + (i['p'] as double));
    if (!(a > 0)) return setState(() => err = 'Fiş toplamı ya da en az bir ürün tutarı gir.');
    final kd = <String, dynamic>{};
    for (final k in kdvRates) {
      final v = num_(kdv[k]!.text);
      if (v > 0) kd[k] = (v * 100).round() / 100;
    }
    final o = deepCopy(widget.x)
      ..['kind'] = 'exp'
      ..['cat'] = 'market'
      ..['store'] = store.text.trim()
      ..['date'] = date
      ..['amount'] = (a * 100).round() / 100
      ..['items'] = items;
    if (kd.isNotEmpty) {
      o['kdv'] = kd;
    } else {
      o.remove('kdv');
    }
    final e = pay.apply(o);
    if (e != null) return setState(() => err = e);
    widget.st.saveExpense(o);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    final s = itemsSum, t = num_(amount.text);
    final kv = kdvRates.fold(0.0, (a, k) => a + num_(kdv[k]!.text));
    final base = t > 0 ? t : s;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ocrBanner(c, widget.x),
      row2([
        Lbl('Mağaza', tf(c, store, hint: 'Örn. Migros')),
        Lbl('Tarih', DateField(date, (v) => setState(() => date = v))),
      ]),
      Lbl('Fiş toplamı (₺)', tf(c, amount, hint: 'Boş bırakırsan ürünler toplanır', numeric: true, onChanged: (_) => setState(() {}))),
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        decoration: BoxDecoration(border: Border.all(color: p.ln, width: 1.5), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(TextSpan(text: 'KDV', style: const TextStyle(fontWeight: FontWeight.w600), children: [
            TextSpan(text: '  fişte yazan tutarlar, isteğe bağlı', style: TextStyle(fontWeight: FontWeight.w400, fontSize: 13, color: p.mut)),
          ])),
          const SizedBox(height: 8),
          Row(children: [
            for (final k in kdvRates) ...[
              if (k != kdvRates.first) const SizedBox(width: 8),
              Expanded(child: Lbl('%$k', tf(c, kdv[k]!, hint: '0,00', numeric: true, onChanged: (_) => setState(() {})))),
            ]
          ]),
          hintText(
              c,
              kv > 0
                  ? 'Toplam KDV ${tl(kv)}${base > 0 ? ' · fiş tutarına oranı ${pct(kv / base * 100, 1)} · KDV hariç ${tl(base - kv)}' : ''}'
                  : 'Fişin altındaki KDV satırlarındaki tutarları oranlarına göre gir.'),
        ]),
      ),
      for (var k = 0; k < its.length; k++)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(children: [
                Row(children: [
                  Expanded(child: tf(c, its[k].n, hint: 'Ürün')),
                  const SizedBox(width: 6),
                  SizedBox(width: 110, child: tf(c, its[k].p, hint: '0,00', numeric: true, onChanged: (_) => setState(() {}))),
                ]),
                const SizedBox(height: 6),
                dd(c, its[k].c, msubs, (v) => setState(() => its[k].c = v)),
              ]),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'Ürünü sil',
              style: IconButton.styleFrom(backgroundColor: p.card, foregroundColor: cRed, minimumSize: const Size(44, 92)),
              onPressed: () => setState(() => its.removeAt(k)),
              icon: const Icon(Icons.close),
            ),
          ]),
        ),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerLeft, child: Btn('+ Ürün ekle', () => setState(() => its.add(_It('', 0, 'diger'))))),
      const SizedBox(height: 8),
      hintText(
          c,
          its.isEmpty
              ? 'Ürün eklemezsen fiş “ayrıntısız” market harcaması olarak kaydedilir.'
              : 'Ürünler toplamı ${tl(s)}${t > 0 && (t - s).abs() > .009 ? ' · fiş toplamıyla fark ${tl(t - s)} (kategorilere oranla dağıtılır)' : ''}'),
      payFields(c, widget.st, pay, () => setState(() {}), base),
      if (err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Small(err!, color: cRed)),
      actions(c, del: widget.x['id'] == null ? null : DelBtn(() => widget.st.deleteExpense(widget.x['id'] as String)), onSave: save),
    ]);
  }
}

// ---------------- bütçe ----------------
Future<void> budgetForm(BuildContext context, Store st) => openSheet(context, 'Aylık bütçe limitleri', (c) => _BudgetForm(st));

class _BudgetForm extends StatefulWidget {
  final Store st;
  const _BudgetForm(this.st);
  @override
  State<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<_BudgetForm> {
  late final Map b = (widget.st.settings['budgets'] as Map?) ?? {};
  late final ctl = {for (final c in cats) c.k: TextEditingController(text: b[c.k] != null ? inNum(b[c.k]) : '')};
  @override
  Widget build(BuildContext c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        hintText(
            c, 'Her kategori için aylık limit gir. Haftalık görünümde limitin haftalık payı, yıllıkta 12 katı kullanılır. Boş bırakılan kategoride limit yok.'),
        Grid([for (final k in cats) Lbl(k.n, tf(c, ctl[k.k]!, hint: 'Limit yok', numeric: true))], minW: 200),
        actions(c, onSave: () {
          final nb = <String, dynamic>{};
          for (final k in cats) {
            final v = num_(ctl[k.k]!.text);
            if (v > 0) nb[k.k] = v;
          }
          widget.st.put(deepCopy(widget.st.settings)..['budgets'] = nb);
          Navigator.of(c).pop();
        }),
      ]);
}

// ---------------- kart ----------------
Future<void> cardForm(BuildContext context, Store st, Item cd) =>
    openSheet(context, cd['id'] == null ? 'Kart ekle' : 'Kartı düzenle', (c) => _CardForm(st, cd));

class _CardForm extends StatefulWidget {
  final Store st;
  final Item cd;
  const _CardForm(this.st, this.cd);
  @override
  State<_CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<_CardForm> {
  late final name = TextEditingController(text: (widget.cd['name'] ?? '') as String);
  late final bank = TextEditingController(text: (widget.cd['bank'] ?? '') as String);
  late final debt = TextEditingController(text: inNum(widget.cd['debt']));
  late final day = TextEditingController(text: widget.cd['day']?.toString() ?? '');
  late final limit = TextEditingController(text: inNum(widget.cd['limit']));
  late final son4 = TextEditingController(text: (widget.cd['son4'] ?? '').toString());
  String? err;
  @override
  Widget build(BuildContext c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        row2([Lbl('Kart adı', tf(c, name, hint: 'Örn. Bonus', autofocus: true)), Lbl('Banka', tf(c, bank), hint: 'isteğe bağlı')]),
        Lbl('Önceki aydan kalan dönem borcu (₺)', tf(c, debt, hint: '0,00', numeric: true)),
        row2([Lbl('Son ödeme günü', tf(c, day, hint: 'Örn. 15', integer: true)), Lbl('Kart limiti', tf(c, limit, numeric: true), hint: 'isteğe bağlı')]),
        Lbl('Kart numarasının son 4 hanesi', tf(c, son4, hint: 'Örn. 6667', integer: true), hint: 'isteğe bağlı · fiş taramada kartı tanımak için'),
        if (err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Small(err!, color: cRed)),
        actions(c, del: widget.cd['id'] == null ? null : DelBtn(() => widget.st.del(widget.cd['id'] as String)), onSave: () {
          if (name.text.trim().isEmpty) return setState(() => err = 'Kart adı gir.');
          final dy = int.tryParse(day.text) ?? 0;
          final l = num_(limit.text);
          widget.st.put(deepCopy(widget.cd)
            ..['kind'] = 'card'
            ..['name'] = name.text.trim()
            ..['bank'] = bank.text.trim()
            ..['debt'] = num_(debt.text)
            ..['day'] = dy >= 1 && dy <= 31 ? dy : null
            ..['limit'] = l > 0 ? l : null
            ..['son4'] = son4.text.trim().length == 4 ? son4.text.trim() : null
            ..['inst'] = widget.cd['inst'] ?? []);
          Navigator.of(c).pop();
        }),
      ]);
}

// ---------------- taksit ----------------
Future<void> instForm(BuildContext context, Store st, Item cd, [Map? i]) =>
    openSheet(context, i == null ? 'Taksit ekle' : 'Taksiti düzenle', (c) => _InstForm(st, cd, i));

class _InstForm extends StatefulWidget {
  final Store st;
  final Item cd;
  final Map? i;
  const _InstForm(this.st, this.cd, this.i);
  @override
  State<_InstForm> createState() => _InstFormState();
}

class _InstFormState extends State<_InstForm> {
  late final i = widget.i ?? {};
  late final desc = TextEditingController(text: (i['desc'] ?? '') as String);
  late final monthly = TextEditingController(text: inNum(i['monthly']));
  late final total = TextEditingController(text: i['total']?.toString() ?? '');
  late final rem = TextEditingController(text: widget.i == null ? '' : instInfo(i).rem.toString());
  String? err;
  List get list => (widget.cd['inst'] as List? ?? const []);
  @override
  Widget build(BuildContext c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        hintText(c, (widget.cd['name'] ?? '') as String),
        Lbl('Açıklama', tf(c, desc, hint: 'Örn. Telefon', autofocus: true)),
        Lbl('Aylık taksit tutarı (₺)', tf(c, monthly, hint: '0,00', numeric: true)),
        row2([Lbl('Toplam taksit sayısı', tf(c, total, integer: true)), Lbl('Kalan taksit', tf(c, rem, integer: true), hint: 'bu ay dahil')]),
        if (err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Small(err!, color: cRed)),
        actions(c,
            del: widget.i == null
                ? null
                : DelBtn(() => widget.st.put(deepCopy(widget.cd)
                  ..['inst'] = [
                    for (final x in list)
                      if (x['id'] != i['id']) x
                  ])), onSave: () {
          final tot = int.tryParse(total.text) ?? 0;
          var r = int.tryParse(rem.text) ?? -1;
          final m = num_(monthly.text);
          if (tot <= 0 || r < 0 || m <= 0) return setState(() => err = 'Tutar, toplam ve kalan taksit sayısını gir.');
          if (r > tot) r = tot;
          final ni = {'id': i['id'] ?? uid(), 'desc': desc.text.trim(), 'monthly': m, 'total': tot, 'start': ymAdd(ym(DateTime.now()), -(tot - r))};
          widget.st.put(deepCopy(widget.cd)..['inst'] = widget.i == null ? [...list, ni] : [for (final x in list) x['id'] == i['id'] ? ni : x]);
          Navigator.of(c).pop();
        }),
      ]);
}

// ---------------- kredi ----------------
Future<void> loanForm(BuildContext context, Store st, Item l) =>
    openSheet(context, l['id'] == null ? 'Kredi ekle' : 'Krediyi düzenle', (c) => _LoanForm(st, l));

class _LoanForm extends StatefulWidget {
  final Store st;
  final Item l;
  const _LoanForm(this.st, this.l);
  @override
  State<_LoanForm> createState() => _LoanFormState();
}

class _Seg {
  final TextEditingController n, m;
  _Seg(int count, double amt)
      : n = TextEditingController(text: count > 0 ? '$count' : ''),
        m = TextEditingController(text: amt > 0 ? inNum(amt) : '');
}

class _LoanFormState extends State<_LoanForm> {
  late final l = widget.l;
  late final name = TextEditingController(text: (l['name'] ?? '') as String);
  late final bank = TextEditingController(text: (l['bank'] ?? '') as String);
  late final monthly = TextEditingController(text: inNum(l['monthly']));
  late final total = TextEditingController(text: l['total']?.toString() ?? '');
  late final String initRem = l['id'] == null ? '' : loanInfo(l).rem.toString();
  late final rem = TextEditingController(text: initRem);
  late final day = TextEditingController(text: l['day']?.toString() ?? '');
  late final principal = TextEditingController(text: inNum(l['principal']));
  late bool variable = l['plan'] is List && (l['plan'] as List).isNotEmpty;
  late final segs = l['plan'] is List && (l['plan'] as List).isNotEmpty
      ? [for (final s in loanPlan(l)) _Seg(s.$1, s.$2)]
      : [_Seg((l['total'] as num?)?.toInt() ?? 0, d(l['monthly'])), _Seg(0, 0)];
  String? err;

  int get segTotal => segs.fold(0, (a, s) => a + (int.tryParse(s.n.text) ?? 0));

  Widget planEditor(BuildContext c) {
    final p = Pal.of(c);
    var from = 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(border: Border.all(color: p.ln, width: 1.5), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Ödeme planı', style: TextStyle(fontWeight: FontWeight.w600)),
        hintText(c, 'Sözleşmedeki ödeme planını sırayla gir. Örneğin 5 taksit × 4.000 ₺, sonra 7 taksit × 4.500 ₺, sonra 4 taksit × 5.200 ₺.'),
        for (var k = 0; k < segs.length; k++)
          () {
            final n = int.tryParse(segs[k].n.text) ?? 0;
            final lbl = n > 0 ? (n == 1 ? '$from. taksit' : '$from–${from + n - 1}. taksitler') : 'Dönem ${k + 1}';
            from += n;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(flex: 4, child: Lbl(lbl, tf(c, segs[k].n, hint: 'Taksit sayısı', integer: true, onChanged: (_) => setState(() {})))),
                const SizedBox(width: 8),
                Expanded(flex: 5, child: Lbl('Taksit tutarı (₺)', tf(c, segs[k].m, hint: '0,00', numeric: true, onChanged: (_) => setState(() {})))),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: IconButton(
                    tooltip: 'Dönemi sil',
                    style: IconButton.styleFrom(backgroundColor: p.card, foregroundColor: cRed, minimumSize: const Size(44, 46)),
                    onPressed: segs.length > 1 ? () => setState(() => segs.removeAt(k)) : null,
                    icon: const Icon(Icons.close),
                  ),
                ),
              ]),
            );
          }(),
        Row(children: [
          Btn('+ Dönem ekle', () => setState(() => segs.add(_Seg(0, 0)))),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Toplam $segTotal taksit · ${tl(segs.fold<double>(0.0, (a, s) => a + (int.tryParse(s.n.text) ?? 0) * num_(s.m.text)))}',
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ]),
      ]),
    );
  }

  void save() {
    final dy = int.tryParse(day.text) ?? 0;
    var r = int.tryParse(rem.text) ?? -1;
    late int tot;
    late double m;
    List<Map<String, dynamic>>? plan;
    if (variable) {
      plan = [
        for (final s in segs)
          if ((int.tryParse(s.n.text) ?? 0) > 0) {'n': int.parse(s.n.text), 'monthly': num_(s.m.text)}
      ];
      if (plan.isEmpty || plan.any((s) => (s['monthly'] as double) <= 0)) {
        return setState(() => err = 'Ödeme planındaki her dönem için taksit sayısı ve tutar gir.');
      }
      tot = plan.fold(0, (a, s) => a + (s['n'] as int));
      m = plan.first['monthly'] as double;
    } else {
      tot = int.tryParse(total.text) ?? 0;
      m = num_(monthly.text);
    }
    if (name.text.trim().isEmpty || tot <= 0 || r < 0 || dy < 1 || dy > 31 || m <= 0) {
      return setState(() => err = 'Ad, taksit tutarı, taksit sayıları ve ödeme gününü (1-31) gir.');
    }
    if (r > tot) r = tot;
    final t = DateTime.now();
    final ld = lastDay(t.year, t.month);
    final nextM = t.day > (dy < ld ? dy : ld) ? ymAdd(ym(t), 1) : ym(t);
    final p0 = num_(principal.text);
    final o = deepCopy(l)
      ..['kind'] = 'loan'
      ..['name'] = name.text.trim()
      ..['bank'] = bank.text.trim()
      ..['monthly'] = m
      ..['total'] = tot
      ..['day'] = dy
      ..['first'] = ymAdd(nextM, -(tot - r))
      ..['principal'] = p0 > 0 ? p0 : null;
    if (plan != null) {
      o['plan'] = plan;
    } else {
      o.remove('plan');
    }
    // ödenen taksit işaretleri: kalan sayı değişmediyse korunur, değiştiyse baştan işaretlenir
    final keep = l['id'] != null && l['paid'] is List && rem.text == initRem && tot == loanTotal(l);
    if (!keep) o['paid'] = [for (var i = 0; i < tot - r; i++) i];
    widget.st.put(o);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        row2([Lbl('Kredi adı', tf(c, name, hint: 'Örn. İhtiyaç kredisi', autofocus: true)), Lbl('Banka', tf(c, bank), hint: 'isteğe bağlı')]),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: variable,
          onChanged: (v) => setState(() => variable = v ?? false),
          title: const Text('Taksit tutarı dönem dönem değişiyor', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('Örneğin ilk 5 ay bir tutar, sonraki aylar başka bir tutar.', style: TextStyle(color: Pal.of(c).mut, fontSize: 13)),
        ),
        const SizedBox(height: 6),
        if (variable)
          planEditor(c)
        else ...[
          Lbl('Aylık taksit (₺)', tf(c, monthly, hint: '0,00', numeric: true)),
          Lbl('Toplam taksit sayısı', tf(c, total, integer: true)),
        ],
        row2([
          Lbl('Kalan taksit', tf(c, rem, integer: true), hint: variable && segTotal > 0 ? '$segTotal taksitten' : null),
          Lbl('Ödeme günü', tf(c, day, hint: 'Örn. 5', integer: true)),
        ]),
        Lbl('Çekilen tutar', tf(c, principal, numeric: true), hint: 'isteğe bağlı'),
        hintText(c,
            'Kalan taksit, henüz ödemediğin taksit sayısıdır. Sonraki ödemeleri Krediler sayfasında her taksidin yanındaki “Ödendi” düğmesiyle işaretlersin.'),
        if (err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Small(err!, color: cRed)),
        actions(c, del: l['id'] == null ? null : DelBtn(() => widget.st.del(l['id'] as String)), onSave: save),
      ]);
}

// ---------------- maaş ----------------
Future<void> salaryForm(BuildContext context, Store st, String month) => openSheet(context, 'Maaş bilgisi', (c) => _SalaryForm(st, month));

class _SalaryForm extends StatefulWidget {
  final Store st;
  final String month;
  const _SalaryForm(this.st, this.month);
  @override
  State<_SalaryForm> createState() => _SalaryFormState();
}

class _SalaryFormState extends State<_SalaryForm> {
  late final cfg = salaryCfg(widget.st);
  late final Map byMonth = Map.of((cfg['byMonth'] as Map?) ?? {});
  late final bool hasOverride = byMonth[widget.month] is Map;
  late bool onlyThis = hasOverride;
  late bool net = hasOverride ? (byMonth[widget.month] as Map)['type'] != 'brut' : cfg['type'] != 'brut';
  late final amount =
      TextEditingController(text: inNum(hasOverride ? (byMonth[widget.month] as Map)['amount'] : (d(cfg['amount']) > 0 ? cfg['amount'] : null)));
  String? err;

  void save() {
    final a = num_(amount.text);
    if (!(a > 0)) return setState(() => err = 'Maaş tutarını gir.');
    final s = Map<String, dynamic>.of(cfg);
    if (onlyThis) {
      byMonth[widget.month] = {'type': net ? 'net' : 'brut', 'amount': a};
    } else {
      byMonth.remove(widget.month);
      s['type'] = net ? 'net' : 'brut';
      s['amount'] = a;
    }
    s['byMonth'] = byMonth;
    widget.st.put(deepCopy(widget.st.settings)..['salary'] = s);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      hintText(c,
          'Net yazarsan eline geçen tutar her ay sabit kabul edilir ve brüt, vergi dilimine göre hesaplanır. Brüt yazarsan brüt sabit kalır; yıl içinde üst dilime geçtikçe netin azalır.'),
      Lbl(
        'Girdiğin tutar',
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Net (eline geçen)')),
            ButtonSegment(value: false, label: Text('Brüt')),
          ],
          selected: {net},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => net = v.first),
        ),
      ),
      Lbl('Aylık maaş (₺)', tf(c, amount, hint: '0,00', numeric: true, autofocus: true)),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: onlyThis,
        onChanged: (v) => setState(() => onlyThis = v ?? false),
        title: Text('Yalnızca ${ymLabel(widget.month)} için', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('İkramiye, zam ya da eksik ay gibi farklı bir tutar için. Seçmezsen tutar tüm aylara uygulanır.',
            style: TextStyle(color: p.mut, fontSize: 13)),
      ),
      if (err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Small(err!, color: cRed)),
      actions(c,
          del: hasOverride
              ? Btn('Aya özel tutarı kaldır', () {
                  byMonth.remove(widget.month);
                  widget.st.put(deepCopy(widget.st.settings)..['salary'] = (Map<String, dynamic>.of(cfg)..['byMonth'] = byMonth));
                  Navigator.of(c).pop();
                }, danger: true)
              : null,
          onSave: save),
    ]);
  }
}

// ---------------- ayarlar ----------------
Future<void> settingsForm(BuildContext context, Store st) => openSheet(context, 'Ayarlar', (c) => _Settings(st));

class _Settings extends StatefulWidget {
  final Store st;
  const _Settings(this.st);
  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  final paste = TextEditingController();
  String msg = '';
  Store get st => widget.st;

  Future<void> pick() async {
    final p = await win.pickFolder('Hane verilerinin yazılacağı klasörü seç (örneğin Bütçem\\veriler)', start: st.dataDir);
    if (p == null) return;
    final m = await st.useFolder(p);
    setState(() => msg = m);
  }

  void load(String txt) {
    final n = st.importText(txt);
    setState(() => msg = n < 0 ? 'Bu bir Hane (Bütçem) yedeği değil.' : '$n kayıt yüklendi. Aynı kayıtlar varsa güncellendi.');
  }

  @override
  Widget build(BuildContext c) {
    final last = st.lastSave;
    return ListenableBuilder(
      listenable: st,
      builder: (c, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (kIsWeb) ...[
          const Text('Kayıtlar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          hintText(c,
              '${st.items.length} kayıt bu cihazda (tarayıcıda) saklanıyor. Hane hesabınla giriş yaptıysan kayıtlar hanenle de eşitlenir; telefonu değiştirsen bile giriş yapınca geri gelir.'),
        ],
        if (!kIsWeb) ...[
          const Text('Veri dosyası', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          hintText(c,
              '${st.items.length} kayıt şu dosyaya her değişiklikte otomatik yazılıyor:\n${st.dataFile}${last != null ? '\nSon kayıt ${pad(last.hour)}:${pad(last.minute)}' : ''}\n\nAynı klasördeki “yedekler” içinde her gün için ayrı bir kopya tutulur (son 90 gün).${st.customDir ? '' : '\n\nŞu an varsayılan konum kullanılıyor. Önceki sürümde kullandığın “veriler” klasörünü (ya da OneDrive içinde bir klasörü) seçersen kayıtlar oraya taşınır ve birleştirilir.'}'),
          Wrap(spacing: 10, runSpacing: 10, children: [
            Btn(st.customDir ? 'Klasörü değiştir' : 'Klasör seç', pick, primary: !st.customDir),
            Btn('Klasörü aç', () => win.openInExplorer(st.dataDir)),
          ]),
        ],
        const SizedBox(height: 20),
        const Text('Yedek', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        hintText(c, 'Tek dosyalık yedek kaydedebilir ya da önceki (tarayıcıdaki) sürümden “Yedeği indir” ile aldığın dosyayı yükleyebilirsin.'),
        Wrap(spacing: 10, runSpacing: 10, children: [
          Btn('Yedeği kaydet', () async {
            if (kIsWeb) {
              webapi.download('hane-yedek-${ymd(DateTime.now())}.json', st.exportText(), 'application/json');
              return setState(() => msg = 'Yedek indirildi.');
            }
            final p = await win.saveJsonFile('Yedeği kaydet', 'butcem-yedek-${ymd(DateTime.now())}.json');
            if (p == null) return;
            try {
              await File(p).writeAsString(st.exportText());
              setState(() => msg = 'Yedek kaydedildi: $p');
            } catch (e) {
              setState(() => msg = 'Kaydedilemedi: $e');
            }
          }),
          Btn('Yedek dosyası yükle', () async {
            if (kIsWeb) {
              final f = await webapi.pickFile('.json,application/json');
              if (f != null) load(await webapi.fileText(f));
              return;
            }
            final p = await win.openJsonFile('Hane yedeğini seç');
            if (p == null) return;
            try {
              load(await File(p).readAsString());
            } catch (e) {
              setState(() => msg = 'Dosya okunamadı: $e');
            }
          }),
        ]),
        const SizedBox(height: 14),
        Lbl('Ya da yedek metnini yapıştır', tf(c, paste, maxLines: 3), hint: 'başka bir kopyadan aldığın yedek metni'),
        Align(alignment: Alignment.centerLeft, child: Btn('Metinden geri yükle', () => load(paste.text))),
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

// ---------------- bordro ----------------
/// Fotoğraf/PDF seçtirir, okur ve kontrol formunu açar.
Future<void> loadBordro(BuildContext context, Store st, String month) async {
  final path = await win.openBordroFile();
  if (path == null || !context.mounted) return;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (c) => const Dialog(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
          SizedBox(width: 18),
          Text('Bordro okunuyor…', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        ]),
      ),
    ),
  );
  final r = await ocrFile(path, st.appDir);
  if (!context.mounted) return;
  Navigator.of(context).pop();
  if (r.error != null || r.toks.isEmpty) {
    await openSheet(
        context,
        'Bordro okunamadı',
        (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              hintText(c, r.error ?? 'Dosyada yazı bulunamadı. Daha net ve düz çekilmiş bir fotoğraf dene ya da bilgileri elle gir.'),
              actions(c, onSave: () {
                Navigator.of(c).pop();
                bordroForm(context, st, emptyBordro(st, month));
              }, saveText: 'Elle gir'),
            ]));
    return;
  }
  final (rec, _) = parseBordro(r.toks);
  rec['month'] = detectMonth(r.toks) ?? month;
  applyLearnedTypes(st, rec);
  if (context.mounted) await bordroForm(context, st, rec, source: path);
}

/// Son bordronun kalem adlarıyla boş bir bordro (elle giriş için).
Item emptyBordro(Store st, String month) {
  final last = bordros(st).isEmpty ? null : bordros(st).last;
  List<Map<String, dynamic>> lines(String k) => [
        for (final e in (last?[k] as List? ?? const [])) {'ad': e['ad'], 'tutar': 0.0, 'tur': e['tur']}
      ];
  return {
    'kind': 'bordro',
    'month': month,
    'kazanc': last == null
        ? [
            {'ad': 'Normal çalışma', 'tutar': 0.0, 'tur': 'ucret'}
          ]
        : lines('kazanc'),
    'ozel': lines('ozel'),
    'bilgi': <String, dynamic>{},
  };
}

void applyLearnedTypes(Store st, Item rec) {
  final m = st.settings['bordroTurler'];
  if (m is! Map) return;
  for (final k in ['kazanc', 'ozel']) {
    for (final e in (rec[k] as List? ?? const [])) {
      final t = m['${k == 'kazanc' ? 'k' : 'o'}:${normKey(e['ad'].toString())}'];
      if (t is String) e['tur'] = t;
    }
  }
}

Future<void> bordroForm(BuildContext context, Store st, Item rec, {String? source}) => openSheet(context,
    st.items.containsKey('bordro-${rec['month']}') && source == null ? 'Bordroyu düzenle' : 'Bordroyu kontrol et', (c) => _BordroForm(st, rec, source));

class _Line {
  final TextEditingController ad, tutar;
  String tur;
  final double? gun;
  _Line(String a, double t, this.tur, this.gun)
      : ad = TextEditingController(text: a),
        tutar = TextEditingController(text: inNum(t));
}

class _BordroForm extends StatefulWidget {
  final Store st;
  final Item rec;
  final String? source;
  const _BordroForm(this.st, this.rec, this.source);
  @override
  State<_BordroForm> createState() => _BordroFormState();
}

class _BordroFormState extends State<_BordroForm> {
  late final rec = widget.rec;
  late final Map bilgi = Map.of((rec['bilgi'] as Map?) ?? {});
  late int year = int.parse((rec['month'] as String).substring(0, 4));
  late int month = int.parse((rec['month'] as String).substring(5));
  TextEditingController _c(Object? v) => TextEditingController(text: v is num && v != 0 ? inNum(v) : '');
  late final brut = _c(rec['brut']), net = _c(rec['net']);
  late final sgk = _c(rec['sgk']), iss = _c(rec['issizlik']), gv = _c(rec['gv']), dv = _c(rec['dv']);
  static const infoFields = [
    ('sskMatrah', 'SSK matrahı'),
    ('gvMatrah', 'Gelir vergisi matrahı'),
    ('kumMatrah', 'Kümülatif vergi matrahı'),
    ('ozelSigInd', 'Özel sigorta indirimi'),
    ('gvIndirim', 'Gelir vergisi indirimi (asgari ücret)'),
    ('dvMuaf', 'Damga vergisi muafiyeti'),
  ];
  late final info = {for (final f in infoFields) f.$1: _c(bilgi[f.$1])};
  late final kaz = [
    for (final e in (rec['kazanc'] as List? ?? const []))
      _Line(e['ad'].toString(), d(e['tutar']), (e['tur'] ?? 'ucret').toString(), (e['gun'] as num?)?.toDouble())
  ];
  late final oz = [for (final e in (rec['ozel'] as List? ?? const [])) _Line(e['ad'].toString(), d(e['tutar']), (e['tur'] ?? 'diger').toString(), null)];
  bool confirmOverwrite = false;

  String get ym0 => '$year-${pad(month)}';

  Item build0() {
    final b = deepCopy(rec);
    b['kind'] = 'bordro';
    b['id'] = 'bordro-$ym0';
    b['month'] = ym0;
    b['brut'] = num_(brut.text);
    b['net'] = num_(net.text);
    b['sgk'] = num_(sgk.text);
    b['issizlik'] = num_(iss.text);
    b['gv'] = num_(gv.text);
    b['dv'] = num_(dv.text);
    b['kazanc'] = [
      for (final l in kaz)
        if (l.ad.text.trim().isNotEmpty || num_(l.tutar.text) != 0)
          {'ad': l.ad.text.trim(), 'tutar': num_(l.tutar.text), 'tur': l.tur, if (l.gun != null) 'gun': l.gun}
    ];
    b['ozel'] = [
      for (final l in oz)
        if (l.ad.text.trim().isNotEmpty || num_(l.tutar.text) != 0) {'ad': l.ad.text.trim(), 'tutar': num_(l.tutar.text), 'tur': l.tur}
    ];
    final bi = Map<String, dynamic>.from(bilgi);
    for (final f in infoFields) {
      final v = num_(info[f.$1]!.text);
      if (v > 0) {
        bi[f.$1] = v;
      } else {
        bi.remove(f.$1);
      }
    }
    b['bilgi'] = bi;
    return b;
  }

  Future<void> save() async {
    final b = build0();
    final exists = widget.st.items.containsKey(b['id']) && (rec['id'] != b['id']);
    if (exists && !confirmOverwrite) {
      setState(() => confirmOverwrite = true);
      return;
    }
    // kaynağı sakla
    if (widget.source != null) {
      try {
        final sep = Platform.pathSeparator;
        final dir = Directory('${widget.st.dataDir}${sep}bordrolar');
        await dir.create(recursive: true);
        final ext = widget.source!.split('.').last.toLowerCase();
        final dest = '${dir.path}$sep$ym0.$ext';
        await File(widget.source!).copy(dest);
        b['dosya'] = 'bordrolar$sep$ym0.$ext';
      } catch (_) {}
    }
    // eski ay kaydı başka aya taşındıysa sil
    if (rec['id'] != null && rec['id'] != b['id']) widget.st.del(rec['id'] as String);
    widget.st.put(b);
    // kalem türlerini hatırla
    final s = deepCopy(widget.st.settings);
    final m = Map<String, dynamic>.from((s['bordroTurler'] as Map?) ?? {});
    for (final l in kaz) {
      if (l.ad.text.trim().isNotEmpty) m['k:${normKey(l.ad.text)}'] = l.tur;
    }
    for (final l in oz) {
      if (l.ad.text.trim().isNotEmpty) m['o:${normKey(l.ad.text)}'] = l.tur;
    }
    widget.st.put(s..['bordroTurler'] = m);
    if (mounted) Navigator.of(context).pop();
  }

  Widget lines(BuildContext c, List<_Line> ls, Map<String, String> types) {
    final p = Pal.of(c);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var k = 0; k < ls.length; k++)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln))),
          child: Row(children: [
            Expanded(flex: 5, child: tf(c, ls[k].ad, hint: 'Kalem adı')),
            const SizedBox(width: 6),
            Expanded(flex: 3, child: tf(c, ls[k].tutar, hint: '0,00', numeric: true, onChanged: (_) => setState(() {}))),
            const SizedBox(width: 6),
            Expanded(
              flex: 4,
              child: DropdownButtonFormField<String>(
                value: types.containsKey(ls[k].tur) ? ls[k].tur : types.keys.last,
                isExpanded: true,
                decoration: deco(c),
                items: [for (final e in types.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))],
                onChanged: (v) => setState(() => ls[k].tur = v ?? ls[k].tur),
              ),
            ),
            IconButton(tooltip: 'Satırı sil', color: cRed, onPressed: () => setState(() => ls.removeAt(k)), icon: const Icon(Icons.close)),
          ]),
        ),
      Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Btn('+ Satır ekle', () => setState(() => ls.add(_Line('', 0, types.keys.last, null)))),
          )),
    ]);
  }

  Widget head(String t) =>
      Padding(padding: const EdgeInsets.fromLTRB(0, 18, 0, 8), child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)));

  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    final b = build0();
    final warns = checkBordro(b);
    final cash = cashOf(b);
    final years = {for (var y = DateTime.now().year - 3; y <= DateTime.now().year + 1; y++) y, year}.toList()..sort();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.source != null)
        hintText(c,
            'Bordrodan okunan bilgiler aşağıda. Bordronla karşılaştır, yanlış okunan bir şey varsa düzelt ve kaydet. Kalem türlerini değiştirirsen sonraki aylarda da öyle tanınır.'),
      row2([
        Lbl(
            'Bordro ayı',
            DropdownButtonFormField<int>(
              value: month,
              decoration: deco(c),
              items: [for (var i = 1; i <= 12; i++) DropdownMenuItem(value: i, child: Text(ay[i - 1]))],
              onChanged: (v) => setState(() {
                month = v ?? month;
                confirmOverwrite = false;
              }),
            )),
        Lbl(
            'Yıl',
            DropdownButtonFormField<int>(
              value: year,
              decoration: deco(c),
              items: [for (final y in years) DropdownMenuItem(value: y, child: Text('$y'))],
              onChanged: (v) => setState(() {
                year = v ?? year;
                confirmOverwrite = false;
              }),
            )),
      ]),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: warns.isEmpty ? cGreen.withValues(alpha: .12) : cAmber.withValues(alpha: .2), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(warns.isEmpty ? 'Toplamlar tutuyor ✓' : 'Kontrol et', style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          if (warns.isEmpty)
            Text(
                'Brüt ${tl(d(b['brut']))} − yasal kesintiler ${tl(yasalSum(b))} − özel kesintiler ${tl(kesSum(b, 'avans') + kesSum(b, 'bes') + kesSum(b, 'sigorta') + kesSum(b, 'borc') + kesSum(b, 'diger'))} = net ${tl(d(b['net']))}')
          else
            for (final w in warns) Text('• $w'),
          const SizedBox(height: 4),
          Text('Bu ay eline geçen: ${tl(cash)}${kesSum(b, 'avans') > 0 ? ' (net ödenen ${tl(d(b['net']))} + avanslar ${tl(kesSum(b, 'avans'))})' : ''}',
              style: TextStyle(color: p.ink, fontWeight: FontWeight.w600)),
        ]),
      ),
      head('Toplamlar ve yasal kesintiler'),
      row2([
        Lbl('Brüt toplamı', tf(c, brut, numeric: true, onChanged: (_) => setState(() {}))),
        Lbl('Net ödenen', tf(c, net, numeric: true, onChanged: (_) => setState(() {})))
      ]),
      row2([
        Lbl('SSK primi', tf(c, sgk, numeric: true, onChanged: (_) => setState(() {}))),
        Lbl('İşsizlik sigortası', tf(c, iss, numeric: true, onChanged: (_) => setState(() {})))
      ]),
      row2([
        Lbl('Gelir vergisi', tf(c, gv, numeric: true, onChanged: (_) => setState(() {}))),
        Lbl('Damga vergisi', tf(c, dv, numeric: true, onChanged: (_) => setState(() {})))
      ]),
      head('Kazançlar'),
      lines(c, kaz, kazTypes),
      head('Özel kesintiler'),
      hintText(c, '“Avans” türündeki kesintiler ay içinde sana önceden ödenmiş sayılır ve eline geçen tutara eklenir.'),
      lines(c, oz, kesTypes),
      head('Vergi bilgileri'),
      Grid([for (final f in infoFields) Lbl(f.$2, tf(c, info[f.$1]!, numeric: true))], minW: 240),
      if (confirmOverwrite)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Small('${ymLabel(ym0)} için zaten bir bordro var. Üzerine yazmak için tekrar Kaydet’e bas.', color: cRed, w: FontWeight.w600),
        ),
      actions(c,
          del: rec['id'] != null && widget.source == null ? DelBtn(() => widget.st.del(rec['id'] as String)) : null,
          onSave: save,
          saveText: confirmOverwrite ? 'Üzerine yaz' : 'Kaydet'),
    ]);
  }
}

// ---------------- rapor ----------------
Future<void> reportForm(BuildContext context, Store st, String month) => openSheet(context, 'PDF rapor', (c) => _ReportForm(st, month));

class _ReportForm extends StatefulWidget {
  final Store st;
  final String month;
  const _ReportForm(this.st, this.month);
  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  late String from = widget.month, to = widget.month;
  bool busy = false;
  String? msg;
  String? done;

  List<String> get monthsAvail {
    final now = ym(DateTime.now());
    final ds = widget.st.all('exp').map((e) => (e['date'] as String).substring(0, 7)).toList()
      ..addAll(bordros(widget.st).map((b) => b['month'] as String))
      ..add(now)
      ..add(widget.month);
    ds.sort();
    var start = ymAdd(ds.first, 0);
    if (ymDiff(start, now) > 60) start = ymAdd(now, -60);
    final end = ds.last.compareTo(now) > 0 ? ds.last : now;
    return [for (var m = start; m.compareTo(end) <= 0; m = ymAdd(m, 1)) m];
  }

  void quick(String f, String t) => setState(() {
        from = f;
        to = t;
        done = null;
      });

  Future<void> make() async {
    final name = from == to ? 'Hane-rapor-$from.pdf' : 'Hane-rapor-${from}_$to.pdf';
    final path = await win.savePdfFile(name);
    if (path == null) return;
    setState(() {
      busy = true;
      msg = null;
      done = null;
    });
    final html = buildReport(widget.st, from, to);
    final err = await htmlToPdf(html, path, widget.st.appDir);
    if (!mounted) return;
    setState(() {
      busy = false;
      msg = err;
      done = err == null ? path : null;
    });
    if (err == null) win.openInExplorer(path);
  }

  @override
  Widget build(BuildContext c) {
    final ms = monthsAvail;
    if (!ms.contains(from)) from = ms.last;
    if (!ms.contains(to)) to = ms.last;
    final now = ym(DateTime.now());
    final y = DateTime.now().year;
    DropdownButtonFormField<String> pick(String v, ValueChanged<String> on) => DropdownButtonFormField<String>(
          value: v,
          isExpanded: true,
          decoration: deco(c),
          menuMaxHeight: 420,
          items: [for (final m in ms.reversed) DropdownMenuItem(value: m, child: Text(ymLabel(m)))],
          onChanged: (x) => setState(() {
            if (x != null) on(x);
            done = null;
          }),
        );
    final count = ymDiff(from, to) + 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      hintText(c,
          'Seçtiğin ayların özetini ve değerlendirmesini içeren bir PDF oluşturulur: harcama dağılımı, önceki aya göre değişimler, bütçe aşımları, gelir ve kalan, nakit/kart dağılımı, bordro, borç durumu ve en büyük harcamalar. Birden fazla ay seçersen başta dönemin genel değerlendirmesi de yer alır.'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final q in [
          ('Bu ay', now, now),
          ('Geçen ay', ymAdd(now, -1), ymAdd(now, -1)),
          ('Son 3 ay', ymAdd(now, -2), now),
          ('Son 6 ay', ymAdd(now, -5), now),
          ('Bu yıl', '$y-01', now),
          ('Geçen yıl', '${y - 1}-01', '${y - 1}-12'),
        ])
          ChoiceChip(
            label: Text(q.$1),
            selected: from == q.$2 && to == q.$3,
            onSelected: (_) => quick(q.$2, q.$3),
          ),
      ]),
      const SizedBox(height: 14),
      row2([
        Lbl(
            'Başlangıç ayı',
            pick(from, (v) {
              from = v;
              if (to.compareTo(from) < 0) to = from;
            })),
        Lbl(
            'Bitiş ayı',
            pick(to, (v) {
              to = v;
              if (from.compareTo(to) > 0) from = to;
            })),
      ]),
      hintText(c, count == 1 ? '${ymLabel(from)} için rapor.' : '$count aylık rapor: ${ymLabel(from)} – ${ymLabel(to)}.'),
      if (count > 36) Small('En fazla 36 ay seçilebilir; ilk 36 ay rapora alınır.', color: cRed),
      if (msg != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Small(msg!, color: cRed, w: FontWeight.w600)),
      if (done != null)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: Small('Rapor kaydedildi ve açıldı: $done', color: cGreen, w: FontWeight.w600)),
      Row(children: [
        if (busy) const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3)),
        if (busy) const Padding(padding: EdgeInsets.only(left: 10), child: Text('PDF hazırlanıyor…')),
        const Spacer(),
        SizedBox(width: 220, child: Btn('PDF oluştur', busy ? null : make, primary: true)),
      ]),
    ]);
  }
}

// ---------------- fiş tarama ----------------
Widget _progress(String t) => Dialog(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
          const SizedBox(width: 18),
          Flexible(child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
        ]),
      ),
    );

/// Düz metni (Canlı Metin / Tesseract) fiş okuyucunun beklediği sözcük konumlarına çevirir.
List<Tok> textToToks(String text) {
  final out = <Tok>[];
  final lines = text.replaceAll('\r', '').split('\n');
  for (var i = 0; i < lines.length; i++) {
    final l = lines[i];
    final re = RegExp(r'\S+');
    for (final m in re.allMatches(l)) {
      out.add(Tok(m.group(0)!, m.start * 10.0, i * 30.0, (m.end - m.start) * 10.0, 20));
    }
  }
  return out;
}

Future<void> scanReceipt(BuildContext context, Store st) async {
  if (kIsWeb) return _scanWeb(context, st);
  final path = await win.openBordroFile(title: 'Fişin fotoğrafını ya da e-arşiv PDF dosyasını seç');
  if (path == null || !context.mounted) return;
  showDialog(context: context, barrierDismissible: false, builder: (c) => _progress('Fiş okunuyor…'));
  final r = await ocrFile(path, st.appDir, rotations: '0,90,180,270', score: fisScore);
  if (!context.mounted) return;
  Navigator.of(context).pop();
  if (r.error != null || r.toks.isEmpty) return _scanFailed(context, st, r.error);
  await _fillReceipt(context, st, r.toks);
}

Future<void> _scanFailed(BuildContext context, Store st, String? error) => openSheet(
    context,
    'Fiş okunamadı',
    (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          hintText(c, error ?? 'Fotoğrafta yazı bulunamadı. Fişi düz bir yüzeye koyup gölgesiz ve yakından çekmeyi dene ya da elle gir.'),
          actions(c, onSave: () {
            Navigator.of(c).pop();
            receiptForm(context, st, {});
          }, saveText: 'Elle gir'),
        ]));

/// Telefon / tarayıcı: fotoğraf çek ya da seç (Tesseract.js) veya Canlı Metin ile kopyalanan metni yapıştır.
Future<void> _scanWeb(BuildContext context, Store st) => openSheet(context, 'Fiş tara', (c) {
      final paste = TextEditingController();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Btn('Fotoğraf çek ya da seç', () async {
          final f = await webapi.pickFile('image/*');
          if (f == null || !c.mounted) return;
          Navigator.of(c).pop();
          if (!context.mounted) return;
          showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => _progress('Fiş okunuyor… (ilk seferde dil dosyası indirildiği için biraz sürebilir)'));
          List<Tok> best = [];
          var bestScore = -1;
          String? error;
          for (final rots in ['0', '90,270', '180']) {
            final res = await webapi.ocrImage(f, rots);
            try {
              final j = jsonDecode(res) as Map;
              if (j['error'] != null) {
                error = 'Fotoğraf okunamadı: ${j['error']}';
                break;
              }
              for (final p in (j['pages'] as List)) {
                final t = textToToks((p['text'] ?? '').toString());
                final sc = fisScore(t);
                if (sc > bestScore) {
                  bestScore = sc;
                  best = t;
                }
              }
            } catch (e) {
              error = 'Fotoğraf okunamadı: $e';
              break;
            }
            if (bestScore >= 18) break; // yön doğru: tutarlar ve fiş sözcükleri bulundu
          }
          if (!context.mounted) return;
          Navigator.of(context).pop();
          if (best.isEmpty || bestScore < 4) return _scanFailed(context, st, error);
          await _fillReceipt(context, st, best);
        }, primary: true, wide: true),
        const SizedBox(height: 18),
        const Text('Ya da Canlı Metin ile', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        hintText(c,
            'iPhone’da fişin fotoğrafını Fotoğraflar’da aç, sağ alttaki metin simgesine dokun, “Tümünü Seç” > “Kopyala” de ve aşağıya yapıştır. Bu yol genellikle daha doğru okur.'),
        tf(c, paste, hint: 'Fiş metnini buraya yapıştır', maxLines: 6),
        Btn('Metinden oku', () async {
          if (paste.text.trim().isEmpty) return;
          final toks = textToToks(paste.text);
          Navigator.of(c).pop();
          if (context.mounted) await _fillReceipt(context, st, toks);
        }, wide: true),
      ]);
    });

Future<void> _fillReceipt(BuildContext context, Store st, List<Tok> toks) async {
  final set = st.settings;
  final f = parseFis(toks, learnedItems: (set['urunTurler'] as Map?) ?? {}, learnedStores: (set['fisMagaza'] as Map?) ?? {});
  final x = <String, dynamic>{
    'kind': 'exp',
    'cat': f.cat,
    if (f.sub != null && f.cat != 'market') 'sub': f.sub,
    'date': f.date ?? ymd(DateTime.now()),
    if (f.total != null) 'amount': f.total,
    if (f.pay != null) 'pay': f.pay,
    if (f.taksit != null) 'taksit': f.taksit,
    '_ocr': true,
    '_warns': [
      ...f.warns,
      if (f.date == null) 'Tarih okunamadı; bugünün tarihi yazıldı.',
      if (f.total == null) 'Toplam tutar okunamadı.',
    ],
    if (f.storeKey != null) '_storeKey': f.storeKey,
    if (f.son4 != null) '_son4': f.son4,
  };
  if (!context.mounted) return;
  if (f.cat == 'market') {
    x['store'] = f.store ?? '';
    x['items'] = [
      for (final i in f.items) {'n': i['n'], 'p': i['p'], 'c': i['c'] ?? 'diger'}
    ];
    if (f.kdv.isNotEmpty) x['kdv'] = f.kdv;
    await receiptForm(context, st, x);
  } else {
    x['note'] = f.store ?? '';
    await expForm(context, st, x);
  }
}

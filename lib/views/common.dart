import 'package:flutter/material.dart';

import '../calc.dart';
import '../data.dart';
import '../forms.dart';
import '../util.dart';
import '../widgets.dart';

/// Ekranların ortak durumu: dönem modu ve referans tarih.
class Ctx {
  final Store st;
  final String mode;
  final DateTime ref;
  const Ctx(this.st, this.mode, this.ref);
  Range get r => range(mode, ref);
  Range get prevR => range(mode, shiftRef(mode, ref, -1));
  String get label => perLabel(mode, ref);
}

const _catIcons = <String, IconData>{
  'market': Icons.shopping_basket_rounded,
  'fatura': Icons.receipt_long_rounded,
  'hobi': Icons.directions_run_rounded,
  'yeme': Icons.restaurant_rounded,
  'ulasim': Icons.directions_bus_rounded,
  'arac': Icons.directions_car_rounded,
  'saglik': Icons.favorite_rounded,
  'giyim': Icons.checkroom_rounded,
  'eglence': Icons.celebration_rounded,
  'ev': Icons.chair_rounded,
  'diger': Icons.category_rounded,
};

const _subIcons = <String, IconData>{
  'fatura/elektrik': Icons.bolt_rounded,
  'fatura/su': Icons.water_drop_rounded,
  'fatura/dogalgaz': Icons.local_fire_department_rounded,
  'fatura/internet': Icons.wifi_rounded,
  'fatura/telefon': Icons.smartphone_rounded,
  'fatura/aidat': Icons.apartment_rounded,
  'fatura/kira': Icons.home_rounded,
  'fatura/dijital': Icons.live_tv_rounded,
  'fatura/abonelik': Icons.autorenew_rounded,
  'arac/yakit': Icons.local_gas_station_rounded,
  'arac/bakim': Icons.build_rounded,
  'arac/lastik': Icons.tire_repair_rounded,
  'arac/hgs': Icons.toll_rounded,
  'arac/otopark': Icons.local_parking_rounded,
  'arac/sigorta': Icons.verified_user_rounded,
  'arac/vergi': Icons.account_balance_rounded,
  'arac/muayene': Icons.fact_check_rounded,
  'arac/yikama': Icons.local_car_wash_rounded,
  'arac/ceza': Icons.gavel_rounded,
  'hobi/spor': Icons.emoji_events_rounded,
  'hobi/terzilik': Icons.content_cut_rounded,
  'hobi/diger': Icons.palette_rounded,
};

/// Harcamanın simgesi (alt türü varsa onun, yoksa kategorinin).
IconData expIcon(Map x) {
  final sub = subOf(x);
  return _subIcons['${x['cat']}/${sub?.k}'] ?? _catIcons[x['cat']] ?? Icons.category_rounded;
}

/// Kategori simgesi.
IconData catIcon(String k) => _catIcons[k] ?? Icons.category_rounded;

Widget txRow(BuildContext c, Store st, Item x) {
  final ct = catOf(x['cat']);
  final sub = subOf(x);
  final t = x['cat'] == 'fatura'
      ? (sub?.n ?? 'Fatura')
      : sub != null && ((x['note'] ?? '') as String).isEmpty
          ? sub.n
          : ((x['store'] ?? '') as String).isNotEmpty
              ? x['store'] as String
              : ((x['note'] ?? '') as String).isNotEmpty
                  ? x['note'] as String
                  : ct.n;
  final extra = [fd(x['date'] as String), ct.n];
  final its = x['items'] as List?;
  if (its != null && its.isNotEmpty) extra.add('${its.length} ürün');
  if (kdvSum(x) > 0) extra.add('KDV ${tl(kdvSum(x))}');
  if (x['pay'] == 'kart') {
    final cd = st.items[x['card']];
    final n = x['taksit'] is num ? (x['taksit'] as num).toInt() : 1;
    extra.add('${cd?['name'] ?? 'Kart'}${n > 1 ? ' · $n taksit' : ''}');
  } else if (x['pay'] == 'nakit') {
    extra.add('Nakit');
  }
  if (sub != null && x['cat'] != 'fatura' && sub.n != t) extra.add(sub.n);
  if (d(x['litre']) > 0) extra.add('${inNum(x['litre'])} L · ${tl(d(x['amount']) / d(x['litre']))}/L');
  if (d(x['km']) > 0) extra.add('${tl0(d(x['km'])).substring(1)} km');
  final note = (x['note'] ?? '') as String;
  if (note.isNotEmpty && note != t) extra.add(note);
  return TxRow(
    color: hex((x['cat'] == 'fatura' || x['cat'] == 'arac' || x['cat'] == 'hobi') && sub != null ? sub.c : ct.c),
    icon: expIcon(x),
    title: t,
    sub: extra.join(' · '),
    amount: tl(d(x['amount'])),
    onTap: () => x['cat'] == 'market' ? receiptForm(c, st, x) : expForm(c, st, x),
  );
}

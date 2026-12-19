// Ortak yardımcılar: para biçimi, sayı okuma, tarih işlemleri.
import 'dart:math' as math;

import 'package:flutter/material.dart';

String _group(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Türk lirası biçimi: ₺1.234,56
String tl(num? n) {
  final v = ((n ?? 0).toDouble() * 100).round();
  final neg = v < 0;
  final a = v.abs();
  return '${neg ? '-' : ''}₺${_group(a ~/ 100)},${(a % 100).toString().padLeft(2, '0')}';
}

/// Kuruşsuz kısa biçim: ₺1.235
String tl0(num? n) {
  final v = (n ?? 0).toDouble().round();
  return '${v < 0 ? '-' : ''}₺${_group(v.abs())}';
}

String pct(num v, [int digits = 0]) => '%${(v.isFinite ? v : 0).toStringAsFixed(digits).replaceAll('.', ',')}';

/// Kullanıcının yazdığı tutarı okur: "1.234,56", "1234.5", "₺ 1.000" ...
double num_(Object? v) {
  if (v is num) return v.isFinite ? v.toDouble() : 0;
  var s = (v ?? '').toString().trim().replaceAll(RegExp(r'\s|₺|tl', caseSensitive: false), '');
  if (RegExp(r'^-?\d{1,3}(\.\d{3})+$').hasMatch(s)) {
    s = s.replaceAll('.', '');
  } else if (s.contains(',')) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  }
  final n = double.tryParse(s);
  return n != null && n.isFinite ? n : 0;
}

double d(Object? v) => v is num ? v.toDouble() : num_(v);

/// Form alanına yazmak için: 1234.5 -> "1234,5"
String inNum(Object? n) {
  if (n == null) return '';
  final v = d(n);
  if (v == 0 && n is! num) return '';
  final r = (v * 100).round() / 100;
  var s = r == r.roundToDouble() ? r.toInt().toString() : r.toString();
  return s.replaceAll('.', ',');
}

String pad(int n) => n.toString().padLeft(2, '0');
String ymd(DateTime x) => '${x.year}-${pad(x.month)}-${pad(x.day)}';
String ym(DateTime x) => '${x.year}-${pad(x.month)}';
DateTime pd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p.length > 2 ? p[2] : 1);
}

String ymAdd(String s, int n) {
  final p = s.split('-').map(int.parse).toList();
  return ym(DateTime(p[0], p[1] + n, 1));
}

int ymDiff(String a, String b) {
  final x = a.split('-').map(int.parse).toList();
  final y = b.split('-').map(int.parse).toList();
  return (y[0] - x[0]) * 12 + (y[1] - x[1]);
}

const ay = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
const ayk = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

String fd(String s) {
  final x = pd(s);
  return '${x.day} ${ayk[x.month - 1]}';
}

String ymLabel(String s) {
  final p = s.split('-').map(int.parse).toList();
  return '${ay[p[1] - 1]} ${p[0]}';
}

DateTime today0() {
  final t = DateTime.now();
  return DateTime(t.year, t.month, t.day);
}

int daysTo(DateTime x) => (x.difference(today0()).inHours / 24).round();
String dueTxt(DateTime x) {
  final n = daysTo(x);
  return n == 0
      ? 'bugün'
      : n == 1
          ? 'yarın'
          : '$n gün kaldı';
}

int lastDay(int y, int m) => DateTime(y, m + 1, 0).day;

String uid() {
  final r = math.Random();
  return DateTime.now().millisecondsSinceEpoch.toRadixString(36) + List.generate(5, (_) => '0123456789abcdefghijklmnopqrstuvwxyz'[r.nextInt(36)]).join();
}

Color hex(String h) => Color(0xFF000000 | int.parse(h.substring(1), radix: 16));

double sumAmt(Iterable<Map<String, dynamic>> xs) => xs.fold(0.0, (a, x) => a + d(x['amount']));

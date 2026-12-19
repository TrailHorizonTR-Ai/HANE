import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../forms.dart';
import '../sync.dart';
import '../widgets.dart';

Future<void> accountSheet(BuildContext context, Sync sy, Store st) => openSheet(context, 'Hane hesabı', (c) => _Account(sy, st));

class _Account extends StatefulWidget {
  final Sync sy;
  final Store st;
  const _Account(this.sy, this.st);
  @override
  State<_Account> createState() => _AccountState();
}

class _AccountState extends State<_Account> {
  Sync get sy => widget.sy;
  bool signup = false, busy = false, showServer = false, keepLocal = true, confirmLeave = false;
  String? msg, err;
  final name = TextEditingController(), mail = TextEditingController(), pass = TextEditingController(), pass2 = TextEditingController();
  final hname = TextEditingController(text: 'Evimiz'), code = TextEditingController();
  late final url = TextEditingController(text: sy.url), key = TextEditingController(text: sy.key);

  Future<void> run(Future<void> Function() f) async {
    setState(() {
      busy = true;
      err = null;
      msg = null;
    });
    try {
      await f();
    } on SyncError catch (e) {
      err = e.msg;
    } catch (e) {
      err = 'Sunucuya ulaşılamadı. İnternet bağlantını ve sunucu ayarlarını kontrol et.';
    }
    if (mounted) setState(() => busy = false);
  }

  Widget errBox(BuildContext c) => Column(children: [
        if (err != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Small(err!, color: cRed, w: FontWeight.w600)),
        if (msg != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Small(msg!, color: cGreen, w: FontWeight.w600)),
      ]);

  Widget server(BuildContext c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        hintText(c,
            'Hesaplar ve eşitleme için Supabase sunucusunun adresi ve “publishable” anahtarı gerekir (kurulum rehberindeki 1. adım). Bu bilgileri bir kez gir; aynı haneye katılacak herkes de aynı bilgileri kullanır.'),
        Lbl('Sunucu adresi (Project URL)', tf(c, url, hint: 'https://xxxx.supabase.co')),
        Lbl('Publishable anahtar', tf(c, key, hint: 'sb_publishable_...')),
        actions(c, onSave: () {
          sy.setServer(url.text, key.text);
          setState(() => showServer = false);
        }, saveText: 'Sunucuyu kaydet'),
      ]);

  @override
  Widget build(BuildContext c) {
    return ListenableBuilder(
      listenable: sy,
      builder: (c, _) {
        final p = Pal.of(c);
        if (!sy.configured || showServer) return server(c);

        // ---------- giriş / kayıt ----------
        if (!sy.signedIn) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            hintText(c,
                'Hesabınla giriş yaptığında Hane kayıtların bu cihaz, bilgisayarın ve telefonun arasında eşitlenir. Hane üyeleri aynı bütçeyi birlikte görür ve girer.'),
            SegmentedButton<bool>(
              segments: const [ButtonSegment(value: false, label: Text('Giriş yap')), ButtonSegment(value: true, label: Text('Hesap oluştur'))],
              selected: {signup},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() {
                signup = v.first;
                err = msg = null;
              }),
            ),
            const SizedBox(height: 14),
            if (signup) Lbl('Adın', tf(c, name, hint: 'Hane üyelerine görünür')),
            Lbl('E-posta',
                TextField(controller: mail, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], decoration: deco(c))),
            Lbl(
                'Şifre',
                TextField(
                    controller: pass,
                    obscureText: true,
                    autofillHints: [signup ? AutofillHints.newPassword : AutofillHints.password],
                    decoration: deco(c, hint: signup ? 'En az 6 karakter' : null))),
            if (signup) Lbl('Şifre (tekrar)', TextField(controller: pass2, obscureText: true, decoration: deco(c))),
            errBox(c),
            Row(children: [
              if (!signup)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => run(() async {
                            if (mail.text.trim().isEmpty) throw const SyncError('Önce e-posta adresini yaz.');
                            await sy.resetPassword(mail.text);
                            msg = 'Şifre yenileme bağlantısı e-postana gönderildi.';
                          }),
                  child: const Text('Şifremi unuttum'),
                ),
              const Spacer(),
              if (busy)
                const Padding(padding: EdgeInsets.only(right: 12), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3))),
              SizedBox(
                width: 200,
                child: Btn(
                    signup ? 'Hesap oluştur' : 'Giriş yap',
                    busy
                        ? null
                        : () => run(() async {
                              if (signup) {
                                if (name.text.trim().isEmpty) throw const SyncError('Adını yaz.');
                                if (pass.text.length < 6) throw const SyncError('Şifre en az 6 karakter olmalı.');
                                if (pass.text != pass2.text) throw const SyncError('Şifreler aynı değil.');
                                final ok = await sy.signUp(mail.text, pass.text, name.text);
                                if (!ok) {
                                  signup = false;
                                  msg = 'Hesabın oluşturuldu. E-postana gelen onay bağlantısına tıkla, sonra buradan giriş yap.';
                                }
                              } else {
                                await sy.signIn(mail.text, pass.text);
                              }
                            }),
                    primary: true),
              ),
            ]),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => showServer = true), child: const Text('Sunucu ayarları'))),
          ]);
        }

        // ---------- hane yok ----------
        if (!sy.inHousehold) {
          final n = widget.st.items.length;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Merhaba ${sy.displayName ?? sy.email ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            hintText(c, 'Şimdi bir hane kur ya da hane üyesinden aldığın davet koduyla katıl.'),
            const Text('Yeni hane kur', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 6),
            Lbl('Hanenin adı', tf(c, hname, hint: 'Örn. Yılmaz ailesi')),
            if (n > 0) hintText(c, 'Bu cihazdaki $n kayıt yeni haneye yüklenecek.'),
            Align(alignment: Alignment.centerLeft, child: Btn('Haneyi kur', busy ? null : () => run(() => sy.createHousehold(hname.text)), primary: true)),
            const Divider(height: 36),
            const Text('Davet koduyla katıl', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 6),
            Lbl('Davet kodu', tf(c, code, hint: 'Örn. 3FA9C1')),
            if (n > 0)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: keepLocal,
                onChanged: (v) => setState(() => keepLocal = v ?? true),
                title: Text('Bu cihazdaki $n kayıt da haneye eklensin', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('İşaretlemezsen bu cihazdaki kayıtlar silinir ve hanenin kayıtları yüklenir.', style: TextStyle(color: p.mut, fontSize: 13)),
              ),
            Align(
                alignment: Alignment.centerLeft,
                child: Btn('Haneye katıl', busy ? null : () => run(() => sy.joinHousehold(code.text, keepLocal: keepLocal || n == 0)))),
            const SizedBox(height: 10),
            errBox(c),
            Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: busy ? null : () => run(sy.signOut), child: const Text('Çıkış yap'))),
          ]);
        }

        // ---------- hane ----------
        final st0 = sy.status;
        final col = st0 == 'idle' ? cGreen : (st0 == 'busy' ? cBlue : cAmber);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sy.householdName ?? 'Hane', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Small('${sy.displayName ?? ''} · ${sy.email ?? ''}'),
              const SizedBox(height: 10),
              Row(children: [
                Icon(st0 == 'idle' ? Icons.cloud_done : (st0 == 'busy' ? Icons.sync : Icons.cloud_off), color: col, size: 20),
                const SizedBox(width: 6),
                Expanded(child: Text(sy.statusText, style: TextStyle(color: col, fontWeight: FontWeight.w600))),
                TextButton(onPressed: sy.syncNow, child: const Text('Şimdi eşitle')),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          const Text('Davet kodu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          hintText(c, 'Eşin ya da aile üyen Hane’yi açıp hesap oluşturduktan sonra bu kodla haneye katılır.'),
          Row(children: [
            SelectableText(sy.inviteCode ?? '—', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 4)),
            const SizedBox(width: 12),
            IconButton(
              tooltip: 'Kopyala',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: sy.inviteCode ?? ''));
                setState(() => msg = 'Davet kodu kopyalandı.');
              },
              icon: const Icon(Icons.copy),
            ),
            TextButton(onPressed: busy ? null : () => run(() async => msg = 'Yeni kod: ${await sy.newInviteCode()}'), child: const Text('Kodu yenile')),
          ]),
          const SizedBox(height: 16),
          Text('Üyeler (${sy.members.length})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          for (final m in sy.members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                  backgroundColor: m.userId == sy.userId ? cGreen : cBlue,
                  foregroundColor: Colors.white,
                  child: Text(m.name.isEmpty ? '?' : m.name.characters.first.toUpperCase())),
              title: Text(m.name + (m.userId == sy.userId ? ' (sen)' : '')),
              subtitle: Text(m.role == 'kurucu' ? 'Kurucu' : 'Üye'),
            ),
          const SizedBox(height: 8),
          errBox(c),
          Wrap(spacing: 10, runSpacing: 10, children: [
            Btn(
                confirmLeave ? 'Emin misin? Ayrıl' : 'Haneden ayrıl',
                busy
                    ? null
                    : () {
                        if (!confirmLeave) return setState(() => confirmLeave = true);
                        run(sy.leaveHousehold);
                      },
                danger: true),
            Btn('Çıkış yap', busy ? null : () => run(sy.signOut)),
          ]),
          const SizedBox(height: 8),
          Small('Haneden ayrılırsan ya da çıkış yaparsan bu cihazdaki kayıtlar yerinde kalır, yalnızca eşitleme durur.'),
        ]);
      },
    );
  }
}

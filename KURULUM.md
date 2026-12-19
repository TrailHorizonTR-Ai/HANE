# Hane kurulum rehberi

Hane üç parçadan oluşur:
- **Windows uygulaması**: bilgisayarda; fiş ve bordro tarama, PDF rapor burada da var.
- **Web uygulaması**: iPhone'da Safari'den ana ekrana eklenir; ücretsizdir. GitHub Pages'ta yayınlanır.
- **Supabase**: hesaplar ve hanenin ortak kayıtları; ücretsiz plan yeterli.

Kayıtlar Supabase'deki kendi projende durur. Uygulamanın kodu GitHub'da durur, kayıtların orada değildir.

---

## 1. Supabase (bir kez, ~10 dakika)

1. <https://supabase.com> adresinde ücretsiz hesap aç.
2. **New project** oluştur:
   - Ad: `hane`.
   - Güçlü bir veritabanı şifresi belirle ve bir yere not et.
   - Bölge: **Central EU (Frankfurt)**.
   - Plan: **Free**.
3. Proje açılınca soldan **SQL Editor > New query** aç. `supabase/hane.sql` dosyasının tamamını yapıştırıp **Run**'a bas. "Success" görmelisin.
4. **Authentication > URL Configuration > Site URL** alanına web uygulamasının adresini yaz (2. adımın sonunda belli olur), örneğin `https://KULLANICI-ADIN.github.io/hane/`. Kayıt onayı e-postasındaki bağlantı bu adrese döner.
   - İstersen **Authentication > Sign In / Providers > Email** altında "Confirm email" seçeneğini kapatabilirsin. Kapatırsan kayıt olunca onay e-postası beklemeden giriş yapılır.
5. **Project Settings > API Keys** (ya da üstteki **Connect** düğmesi) bölümünden iki bilgiyi kopyala:
   - **Project URL** (`https://xxxx.supabase.co`)
   - **Publishable key** (`sb_publishable_...`)

   Bu ikisini `lib/config.dart` dosyasına yaz. Yazmazsan herkes ilk açılışta Hesap > Sunucu ayarları'ndan girmek zorunda kalır.
   > **Secret key**'i (`sb_secret_...`) hiçbir yere yazma ve kimseyle paylaşma.

Ücretsiz plandaki proje bir hafta hiç kullanılmazsa duraklatılır. Supabase seni önceden e-postayla uyarır; panelden tek tıkla yeniden açılır. Her gün kullanılan bir hane için sorun olmaz.

## 2. Web uygulaması: GitHub Pages (bir kez, ~10 dakika)

1. <https://github.com> adresinde ücretsiz hesap aç.
2. **New repository** oluştur:
   - Ad: `hane`.
   - Görünürlük: **Public** (ücretsiz Pages için gerekli; depoda yalnızca uygulamanın kodu olur).
3. Bu klasörün (`flutter_uygulama`) **içindekileri** depoya yükle:
   - `lib`, `web`, `assets`, `supabase`, `.github` klasörleri ve `pubspec.yaml` mutlaka yüklenmeli.
   - En kolayı **GitHub Desktop**. İstersen depo sayfasındaki **Add file > Upload files** alanına klasörleri sürükleyip bırakabilirsin.
4. Depoda **Settings > Pages > Build and deployment > Source** seçeneğini **GitHub Actions** yap.
5. **Actions** sekmesinde "Hane web yayini" çalışır (3-5 dakika). Bittiğinde adres şöyle olur: `https://KULLANICI-ADIN.github.io/hane/`

Uygulamayı güncellemek için değişen dosyaları depoya yeniden yüklemen yeterli; site kendiliğinden yeniden yayınlanır.

## 3. iPhone

1. Safari'de web uygulamasının adresini aç.
2. **Paylaş > Ana Ekrana Ekle > Ekle** de. Hane simgesi ana ekranda olur ve tam ekran açılır.
3. Sağ üstteki kişi simgesine dokun ve şu sırayla ilerle:
   - **Hesap oluştur**
   - E-postandaki onay bağlantısına tıkla
   - **Giriş yap**
   - **Davet koduyla katıl**
4. Fiş tarama için üstteki tarama simgesine dokun:
   - **Fotoğraf çek ya da seç**: fiş telefonda okunur, internete gönderilmez. İlk seferde okuma motoru yaklaşık 5 MB indirir.
   - **Canlı Metin**: Fotoğraflar'da fişi aç, metin simgesine dokun, Tümünü Seç > Kopyala de ve Hane'ye yapıştır. Genellikle daha doğru okur.

## 4. Bilgisayar (Windows)

1. `Windows uygulamasini derle.cmd` dosyasını çalıştır. Uygulamanın adı artık **Hane**; masaüstü kısayolu da buna göre değişir.
2. Hane'de üstteki **Hesap** düğmesine bas ve şu sırayla ilerle:
   - **Hesap oluştur** ya da **Giriş yap**
   - **Haneyi kur**: bilgisayardaki bütün kayıtların haneye yüklenir.
3. Hesap ekranındaki **davet kodunu** telefonda ve eşinin hesabında gir.

## Bilmen gerekenler

- **İnternet:** Kayıtlar her cihazda da saklanır. İnternet yokken yaptığın değişiklikler bağlantı gelince gönderilir. Telefonda uygulamanın açılması için internet gerekir.
- **Aynı anda düzenleme:** İki kişi aynı kaydı aynı anda değiştirirse son kaydeden geçerli olur.
- **Telefonda olmayanlar:** Bordro okuma ve PDF rapor yalnızca bilgisayarda var. Telefonda bordroyu elle girebilirsin.
- **Maaş:** Maaş ve bordro şimdilik hane için tek bir kişinin bilgisi olarak tutulur.

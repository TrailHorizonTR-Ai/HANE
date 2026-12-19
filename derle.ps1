# Hane - Flutter Windows uygulamasını derler ve kısayolları oluşturur.
$ErrorActionPreference = 'Stop'
$src  = Split-Path -Parent $MyInvocation.MyCommand.Path      # ...\Bütçem\flutter_uygulama
$root = Split-Path -Parent $src                              # ...\Bütçem
$ico  = Join-Path $src 'assets\hane.ico'
if (-not (Test-Path $ico)) { $ico = Join-Path $root 'uygulama\butcem.ico' }
$dest = Join-Path $root 'program'

function Dur($m) { Write-Host ''; Write-Host $m -ForegroundColor Red; Read-Host 'Kapatmak için Enter'; exit 1 }

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Dur ("Flutter bulunamadı.`n1) https://docs.flutter.dev/get-started/install/windows/desktop adresinden Flutter SDK'yı kur ve PATH'e ekle.`n" +
       "2) Visual Studio 2022 (Community yeterli) kurulumunda 'C++ ile masaüstü geliştirme' iş yükünü seç.`n" +
       "3) Yeni bir komut penceresinde 'flutter doctor' çalıştırıp Windows satırının yeşil olduğunu gör, sonra bu dosyayı tekrar çalıştır.")
}

# Flutter/CMake Türkçe karakterli yollarda sorun çıkarabildiği için derleme ASCII bir klasörde yapılır.
$parent = Split-Path -Parent $root
if ($parent -match '^[\x00-\x7F]+$') { $build = Join-Path $parent 'butcem_derleme' } else { $build = Join-Path $env:SystemDrive 'ButcemDerleme' }
Write-Host "Kaynak kopyalanıyor: $build"
New-Item -ItemType Directory -Force -Path $build | Out-Null
robocopy $src $build /E /NFL /NDL /NJH /NJS /XD build .dart_tool windows | Out-Null
if ($LASTEXITCODE -ge 8) { Dur 'Kaynak dosyalar kopyalanamadı.' }
Set-Location $build

if (-not (Test-Path (Join-Path $build 'windows\runner\main.cpp'))) {
  Write-Host 'Windows proje dosyaları oluşturuluyor...'
  flutter create --platforms=windows --project-name butcem --org com.butcem .
  if ($LASTEXITCODE -ne 0) { Dur 'flutter create başarısız oldu.' }
  Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path $build 'test\widget_test.dart')
}

# pencere başlığı, boyutu, program adı ve simgesi
$mc = Join-Path $build 'windows\runner\main.cpp'
$t = [IO.File]::ReadAllText($mc)
$t = $t -replace 'window\.Create\(L"[^"]*"', 'window.Create(L"Hane"'
$t = $t -replace 'Win32Window::Size size\(\d+, \d+\)', 'Win32Window::Size size(1320, 900)'
[IO.File]::WriteAllText($mc, $t)
$cm = Join-Path $build 'windows\CMakeLists.txt'
$t = [IO.File]::ReadAllText($cm)
$t = $t -replace 'set\(BINARY_NAME "[^"]*"\)', 'set(BINARY_NAME "Hane")'
[IO.File]::WriteAllText($cm, $t)
$rc = Join-Path $build 'windows\runner\Runner.rc'
if (Test-Path $rc) {
  $t = [IO.File]::ReadAllText($rc)
  $t = $t -replace '(VALUE "(FileDescription|ProductName|InternalName)", )"[^"]*"', '$1"Hane"'
  $t = $t -replace '(VALUE "OriginalFilename", )"[^"]*"', '$1"Hane.exe"'
  [IO.File]::WriteAllText($rc, $t)
}
if (Test-Path $ico) { Copy-Item -Force $ico (Join-Path $build 'windows\runner\resources\app_icon.ico') }

Write-Host 'Paketler alınıyor...'
flutter pub get
if ($LASTEXITCODE -ne 0) { Dur 'flutter pub get başarısız oldu (internet bağlantısını kontrol et).' }
Write-Host 'Derleniyor (ilk seferde birkaç dakika sürebilir)...'
flutter build windows --release
if ($LASTEXITCODE -ne 0) { Dur "Derleme başarısız oldu. 'flutter doctor' çıktısını kontrol et." }

$rel = Join-Path $build 'build\windows\x64\runner\Release'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
robocopy $rel $dest /MIR /NFL /NDL /NJH /NJS | Out-Null
if ($LASTEXITCODE -ge 8) { Dur 'Program klasörüne kopyalanamadı (uygulama açıksa kapatıp tekrar dene).' }
New-Item -ItemType Directory -Force -Path (Join-Path $root 'veriler') | Out-Null

$exe = Join-Path $dest 'Hane.exe'
if (-not (Test-Path $exe)) { $exe = Join-Path $dest 'butcem.exe' }
$ws  = New-Object -ComObject WScript.Shell
foreach ($t2 in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
  # eski "Bütçem" kısayolunun yerini "Hane" alır
  Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path $t2 'Bütçem.lnk')
  $s = $ws.CreateShortcut((Join-Path $t2 'Hane.lnk'))
  $s.TargetPath = $exe
  $s.Arguments = ''
  $s.WorkingDirectory = $dest
  if (Test-Path $ico) { $s.IconLocation = $ico }
  $s.Description = 'Hane - ev bütçesi, kartlar, krediler ve maaş'
  $s.Save()
}
Write-Host ''
Write-Host 'Hane derlendi:' -ForegroundColor Green
Write-Host "  $exe"
Write-Host 'Masaüstü ve Başlat menüsündeki "Hane" kısayolu bu uygulamayı açıyor (eski "Bütçem" kısayolu kaldırıldı).'
Write-Host "Veriler: $root\veriler (uygulama bu klasörü kendiliğinden kullanır)"
Start-Process $exe
Start-Sleep -Seconds 3

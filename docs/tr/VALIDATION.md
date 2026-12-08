# GENESIS Doğrulama ve Geçerleme Raporu

## 1. Doğrulama Durumu

GENESIS erken aşama araştırma yazılımıdır.

Mevcut kanıtlar belirli yazılım doğrulama sonuçlarını
ve ön sayısal davranışları ortaya koymaktadır.

Bağımsız fiziksel geçerleme henüz tamamlanmamıştır.

Proje aşağıdaki kategorileri birbirinden ayırır:

- Yazılım doğrulaması.
- Sayısal doğrulama.
- Regresyon testleri.
- Korunum testleri.
- Grid yakınsaması.
- Bağımsız fiziksel geçerleme.

Bir kategoride başarılı olmak diğer bütün
kategorilerde başarı sağlandığı anlamına gelmez.

## 2. Yazılım Doğrulaması

Otomatik test paketi şu komutla çalıştırılır:

    ctest --test-dir build --output-on-failure

Kaydedilen geliştirme referansında sekiz test başarılıdır.

Test paketi yapılandırma doğrulaması, komut satırı
ayrıştırma, GPU bellek altyapısı, checkpoint bütünlüğü
ve restart eşdeğerliğini kapsar.

Sonuçlar kayıtlı geliştirme ortamı ve test edilen
yapılandırmalar için geçerlidir.

## 3. Silindir Akış Deneyi

Yapılandırma:

| Parametre | Değer |
|---|---:|
| Grid | 1024 x 512 |
| Çap | 64 |
| Reynolds sayısı | 150 |
| Giriş hızı | 0.06 |
| Relaxation time | 0.5768 |
| İterasyon | 60000 |

Sonuçlar:

| Büyüklük | Değer |
|---|---:|
| Ortalama Cd | 1.506007 |
| Ortalama Cl | -0.011239 |
| Cl standart sapması | 0.409727 |
| Minimum Cl | -0.611091 |
| Maksimum Cl | 0.588438 |
| Ön Strouhal tahmini | 0.21262 |

Alternatif girdap kopması gözlemlendi.

Durum: ön nitel kanıt.

Eşleşen sınır koşullarına sahip bağımsız bir
benchmark ile nicel karşılaştırma gereklidir.

## 4. Simetrik Kanat Profili Deneyi

Geometri: NACA 0012.

| Parametre | Değer |
|---|---:|
| Grid | 2048 x 1024 |
| Veter | 256 |
| Reynolds sayısı | 1000 |
| Hücum açısı | 0 derece |
| Giriş hızı | 0.06 |
| İterasyon | 100000 |

Son analiz penceresi 80000. iterasyonda başlar
ve 201 kuvvet örneği içerir.

| Büyüklük | Değer |
|---|---:|
| Ortalama Cd | 0.12372307 |
| Cd standart sapması | 0.00010017 |
| Ortalama Cl | 0.00001469 |
| Cl RMS | 0.00006904 |
| Maksimum mutlak Cl | 0.00018588 |
| Zamansal Cd sapması | %0.147059 |

Ön kabul kriterleri:

| Kriter | Eşik | Durum |
|---|---:|---|
| Mutlak ortalama Cl | 0.001 altında | BAŞARILI |
| Ortalama Cd | Pozitif | BAŞARILI |
| Zamansal Cd sapması | %1 altında | BAŞARILI |

Gözlemlenen simetri, seçilen simetrik geometri
ve sıfır hücum açısıyla tutarlıdır.

Bu kriterler aerodinamik katsayıların mutlak
fiziksel doğruluğunu kanıtlamaz.

## 5. Runtime Çözücü Regresyonu

Orijinal rüzgar tüneli çözücüsü ve runtime
yapılandırılabilir çözücü aynı koşullarda karşılaştırıldı.

| Metrik | Ölçülen | Eşik | Durum |
|---|---:|---:|---|
| Ortalama Cd bağıl farkı | %0.000037 | %0.5 | BAŞARILI |
| Ortalama Cl mutlak farkı | 0.000004115 | 0.0005 | BAŞARILI |
| Cd RMSE | 0.000000888 | 0.001 | BAŞARILI |
| Cl RMSE | 0.000044949 | 0.001 | BAŞARILI |
| Runtime mutlak ortalama Cl | 0.000018807 | 0.001 | BAŞARILI |

Durum: beş regresyon kriterinin tamamı başarılı.

Bu sonuç aynı temel sayısal modelin iki uygulaması
arasındaki uyumu gösterir.

Modelin bağımsız fiziksel doğruluğunu kanıtlamaz.

## 6. Grid Yakınsaması

Üç grid seviyesi değerlendirildi.

| Parametre | Kaba | Orta | İnce |
|---|---:|---:|---:|
| Nx | 1024 | 2048 | 4096 |
| Ny | 512 | 1024 | 2048 |
| Veter | 128 | 256 | 512 |
| İterasyon | 50000 | 100000 | 200000 |
| Relaxation time | 0.52304 | 0.54608 | 0.59216 |
| Ortalama Cd | 0.124897429 | 0.123723120 | 0.122630200 |
| Ortalama Cl | 0.000173261 | 0.000018807 | 0.000008465 |
| Zamansal Cd sapması | %0.086299 | %0.147205 | %0.250554 |

Üç deney de Reynolds sayısı 1000, giriş hızı 0.06
ve sıfır hücum açısı kullanır.

Boyutsuz simülasyon süresi 23.4375 konvektif
zaman birimidir.

Çalışma akustik ölçeklendirme kullanır ve
relaxation time grid seviyeleri arasında değişir.

Hesaplanan sonuçlar:

| Metrik | Değer |
|---|---:|
| Kaba-orta Cd farkı | %0.940219 |
| Orta-ince Cd farkı | %0.883360 |
| Gözlemlenen mertebe | 0.103624 |
| Richardson ekstrapolasyonu | 0.107954045 |
| Gösterge niteliğindeki ince grid GCI | %14.959768 |

Durum: asimptotik yakınsama KANITLANAMADI.

Düşük gözlemlenen yakınsama mertebesi,
ekstrapolasyon sonucunun güvenilir yorumlanmasını engeller.

GCI doğrulanmış belirsizlik sınırı yerine tarihsel
ve gösterge niteliğinde bir hesaplama olarak saklanır.

## 7. Checkpoint Bütünlük Doğrulaması

Checkpoint testleri şunları kapsar:

- Serileştirme ve geri yükleme.
- Mevcut checkpoint dosyasının değiştirilmesi.
- Uyumsuz yapılandırmanın reddedilmesi.
- Geçersiz iterasyon değerinin reddedilmesi.
- Bozuk verinin reddedilmesi.
- Eksik dosyanın reddedilmesi.
- Beklenmeyen ek verinin reddedilmesi.

Kaydedilen checkpoint birim testleri başarılıdır.

Checksum kazara oluşan bozulmaları tespit etmek
için kullanılır, kötü niyetli değişikliklere karşı
kriptografik güvence sağlamaz.

## 8. İlk Restart Regresyon Başarısızlığı

4000 iterasyonluk kesintisiz simülasyon,
2000. iterasyondan yeniden başlatılan simülasyonla
karşılaştırıldı.

Son popülasyon checkpoint dosyaları byte düzeyinde
tamamen aynıydı.

Ancak kuvvet geçmişleri aynı değildi.

Maksimum mutlak farklar:

| Büyüklük | Fark |
|---|---:|
| Fx | 5.848e-7 |
| Fy | 6.4373016322e-6 |
| Cd | 5.082e-6 |
| Cl | 5.5879354082e-5 |

Seçilen Cl toleransı 1e-5 idi.

Durum: kuvvet geçmişi eşdeğerliği BAŞARISIZ.

Popülasyon state bilgisi byte düzeyindeki
karşılaştırmayı geçti.

Problem deterministik FP64 kuvvet reduction
uygulamasıyla giderildi.

## 9. Deterministik Restart Regresyonu

Yapılandırma:

| Parametre | Değer |
|---|---:|
| Grid | 512 x 256 |
| Veter | 64 |
| Reynolds sayısı | 1000 |
| Giriş hızı | 0.06 |
| Restart iterasyonu | 2000 |
| Son iterasyon | 4000 |
| Popülasyon sayısı | 1179648 |
| Checkpoint boyutu | 4718648 byte |

Sonuçlar:

| Kriter | Sonuç |
|---|---|
| Checkpoint byte eşitliği | BAŞARILI |
| Maksimum popülasyon hatası | 0 |
| Popülasyon RMSE | 0 |
| Farklı popülasyon bitleri | 0 |
| Farklı kuvvet CSV satırları | 0 |
| Farklı prob CSV satırları | 0 |

Her iki son checkpoint aynı SHA-256 özetini üretti:

    e2cc77036250d90ddbda9430578c9147a352ec997da801a8a191df5b47f606f5

Durum: test edilen yapılandırmada BAŞARILI.

Otomatik entegrasyon testi bu regresyonu korur.

Sonuç bütün GPU mimarileri, derleyici sürümleri
ve yapılandırmalar için bit düzeyinde eşdeğerliği
kanıtlamaz.

## 10. Açık Alan Kütle Diagnostikleri

Kütle diagnostik uygulaması aşağıdaki katkıları ayırır:

- Birleşik streaming ve collision katkısı.
- Sınır koşullarının üzerine yazma katkısı.
- Toplam kütle değişimi.
- Yerel collision residual.
- Çıkarma yoluyla tahmin edilen streaming katkısı.

Geleneksel FP32 deneyinde örneklenen ortalama
collision residual değeri yaklaşık:

    +0.006941227056086

On collision residual örneğinin tamamı pozitifti.

FP64 lattice ağırlık deneyinde:

    -0.0004629865288734

Ortalama residual mutlak büyüklüğü yaklaşık
yüzde 93.329904 azaldı.

Durum: sistematik collision sapması tespit edildi.

Eksiksiz kümülatif açık alan kütle bütçesi
henüz tamamlanmadı.

## 11. Periyodik Korunum Doğrulaması

Precision laboratuvarı katı sınırları, girişleri
ve çıkışları deneyden çıkarır.

Yapılandırma:

| Parametre | Değer |
|---|---:|
| Grid | 256 x 256 |
| İterasyon | 20000 |
| Relaxation time | Yaklaşık 0.52304 |
| Sınırlar | Her iki yönde periyodik |
| Diagnostik aralığı | 1000 |
| Model başına örnek | 20 |

Başlangıç durumu sinüzoidal yoğunluk ve hız
pertürbasyonları içerir.

Bütün varyantlar FP32 popülasyon depolaması kullanır.

Maksimum mutlak örneklenen sapmalar:

| Model | Kütle | X momentum | Y momentum |
|---|---:|---:|---:|
| Geleneksel FP32 | 18.6389524 | 0.7502620 | 5.69919e-4 |
| Mixed FP64 weights | 0.0583028 | 0.0040494 | 2.50533e-4 |
| Zero-centered FP32 | 1.34881e-4 | 0.7516657 | 2.93610e-5 |
| Zero-centered mixed | 9.56466e-4 | 0.0058655 | 3.99928e-5 |
| Zero-centered FP64 compute | 3.14411e-5 | 3.24906e-5 | 0 |
| Conservative FP32 | 2.22581e-5 | 2.60113e-5 | 3.71129e-6 |

Ölçümler her modelin kendi başlangıç durumuna
göre global lattice birimindeki sapmalardır.

Hücre başına hata sınırları değildir.

Farklı popülasyon temsilleri farklı başlangıç
yuvarlama özellikleri oluşturur.

## 12. Conservative FP32 Kabul Kriterleri

Her maksimum mutlak örneklenen korunum sapması
için ön kabul eşiği 1e-4 olarak belirlenmiştir.

| Kriter | Ölçülen | Durum |
|---|---:|---|
| Maksimum kütle sapması | 2.22581e-5 | BAŞARILI |
| Maksimum X momentum sapması | 2.60113e-5 | BAŞARILI |
| Maksimum Y momentum sapması | 3.71129e-6 | BAŞARILI |
| FP32 popülasyon depolaması | Evet | BAŞARILI |
| FP32 collision hesaplaması | Evet | BAŞARILI |

Durum: seçilen periyodik deneyde BAŞARILI.

Bu eşik projeye özgü ön kabul kriteridir.
Yerleşik bir endüstri standardı değildir.

Deneysel operatör henüz sistematik sağlamlık
testlerinden geçmemiştir.

Yerel alan doğruluğu ve fiziksel popülasyon
pozitifliği henüz doğrulanmamıştır.

## 13. Doğrulama Matrisi

| Alan | Durum |
|---|---|
| Otomatik yazılım testleri | BAŞARILI |
| Runtime uygulama regresyonu | BAŞARILI |
| Checkpoint bütünlüğü | BAŞARILI |
| Kontrollü restart eşdeğerliği | BAŞARILI |
| Deterministik kuvvet diagnostikleri | BAŞARILI |
| Simetrik kanat profili ön kriterleri | BAŞARILI |
| Periyodik conservative FP32 deneyi | BAŞARILI |
| Asimptotik grid yakınsaması | KANITLANAMADI |
| Eksiksiz açık alan kütle bütçesi | TAMAMLANMADI |
| Bağımsız fiziksel geçerleme | BEKLİYOR |
| Conservative operatör sağlamlığı | BEKLİYOR |
| Conservative operatör CFD entegrasyonu | BEKLİYOR |
| Platformlar arası tekrarlanabilirlik | KANITLANAMADI |

## 14. Gerekli Gelecek Doğrulamaları

Gelecek çalışmalar şunları içermelidir:

- Analitik shear-wave decay doğrulaması.
- Taylor-Green vortex karşılaştırması.
- Kontrollü relaxation-time parametre taramaları.
- Hız ve yoğunluk pertürbasyon taramaları.
- Uzun süreli kararlılık deneyleri.
- Fiziksel popülasyon pozitifliği kontrolleri.
- FP64 referanslarla yerel alan karşılaştırmaları.
- Bağımsız silindir ve kanat profili benchmarkları.
- İyileştirilmiş eğrisel sınır uygulamaları.
- Tekrarlanan grid yakınsama çalışmaları.
- Eksiksiz sınır kütle ve momentum akısı bütçeleri.

## 15. Kanıtlar ve İzlenebilirlik

İlgili analiz scriptleri ve tarihsel kayıtlar:

- scripts/analyze_wind_tunnel.py
- scripts/compare_solvers.py
- scripts/grid_convergence.py
- scripts/validate_restart.py
- scripts/validate_deterministic_restart.py
- tests/restart_integration_test.py
- validation/grid_convergence_baseline.txt
- validation/restart_baseline.txt
- validation/mass_budget_v1.csv
- validation/mass_budget_v2.csv
- validation/mass_budget_fp64_weights.csv
- validation/precision_lab_v4.csv

Repository seçilen doğrulama kayıtlarını korur.

Büyük simülasyon çıktıları Git dışında tutulur.

Burada özetlenen kanıtlar mühendislik kullanımına
uygunluk veya üretime hazır olma sertifikası değildir.

## 16. Analitik Shear-Wave Decay Doğrulaması

Tarih: 2026-12-08.

Periyodik 256 x 256 grid üzerinde 12000 iterasyon,
0.02 başlangıç hız genliği, 4 dalga sayısı ve
yaklaşık 0.52304 relaxation time kullanıldı.

Analitik viskozite: 0.00768.

| Metrik | FP64 compute | Conservative FP32 |
|---|---:|---:|
| Ölçülen viskozite | 0.00768615482831 | 0.00768615325421 |
| Viskozite hatası (%) | 0.0801409936 | 0.0801204976 |
| Maksimum normalize L2 | 0.000801571608 | 0.000801545488 |
| Minimum fiziksel popülasyon | 0.0261444443863 | 0.0261444443863 |
| Maksimum kütle sapması | 0.000175001754542 | 0.0000960151082836 |
| Maksimum X momentum sapması | 0 | 0.000227914988727 |
| Maksimum Y momentum sapması | 0 | 0.00000235879747379 |

Her iki operatör viskozite, alan hatası ve örneklenen
popülasyon pozitifliği ön kabul kriterlerini karşıladı.

Viskozite regresyonunda ilk 1000 iterasyondan önceki
örnekler kullanılmadı.

Conservative FP32 X momentum sapması önceki periyodik
deneyin 1e-4 korunum eşiğini aştı.

FP64 referansının kütle sapması da bu eşiği aştı.
Bu eşik mevcut deneyin önceden belirlenen kabul
kriterlerinden biri değildi.

Durum: analitik doğrulama başarılı.
Genel korunum sağlamlığı henüz kanıtlanmadı.

Her iki model FP32 popülasyon depolaması kullanır.
Pozitiflik ve korunum ölçümleri 500 iterasyon
aralıklarla gerçekleştirildi.

Ham veri: validation/shear_wave_baseline.csv.

# GENESIS Mühendislik Günlüğü

## 1. Amaç

Bu belge GENESIS geliştirme sürecinde alınan mühendislik
kararlarını, sayısal hataları, deneysel sonuçları ve
henüz çözülememiş problemleri kayıt altına alır.

Başarısızlıklar bilinçli olarak korunmaktadır.

Bu bir pazarlama belgesi değil, mühendislik kaydıdır.
Bazı geliştirici notları eser miktarda küfür içerebilir.

## 2. Geliştirme Ortamı

Temel geliştirme ortamı:

- NVIDIA GeForce RTX 4060 Laptop GPU.
- 8 GB GPU belleği.
- WSL2 üzerinde Ubuntu.
- NVIDIA CUDA.
- C++20 host kodu.
- CUDA C++17 device kodu.
- CMake.
- Python, NumPy ve Matplotlib.
- Git sürüm kontrol sistemi.

Geliştirme ve doğrulama çalışmaları özel HPC altyapısı
yerine tüketici sınıfı donanım üzerinde gerçekleştirilmiştir.

## 3. İlk GPU Altyapısı

İlk geliştirme aşamasında aşağıdaki altyapılar oluşturuldu:

- CUDA cihaz başlatma.
- CUDA hata yönetimi.
- RAII tabanlı GPU bellek yönetimi.
- Host ve device arasında veri transferi.
- GPU sıcaklık takibi.
- Temel çalıştırma ve doğrulama altyapısı.

DeviceBuffer, CUDA bellek tahsislerini yönetmek ve
manuel bellek sahipliği hatalarını azaltmak için geliştirildi.

Uzun süreli hesaplama yüklerinde donanım riskini
azaltmak amacıyla thermal guard oluşturuldu.

Bu mekanizma donanım seviyesindeki korumaların yerine
geçmez ve acil durum state kurtarmasını garanti etmez.

## 4. Parametrik Geometri ve Tasarım Optimizasyonu

NACA dört basamaklı kanat profili geometrisi,
parametrik kamburluk ve kalınlık dağılımlarıyla oluşturuldu.

Evrimsel optimizasyon prototipi geliştirildi.

4096 aday tasarım, 200 nesil boyunca değerlendirildi.

Toplam değerlendirme sayısı 819200 oldu.

Aerodinamik amaç fonksiyonu doğrudan CFD çözümü
yerine analitik bir surrogate modele dayanıyordu.

Bu ayrım önemlidir.

Prototip GPU destekli tasarım aramasını gösterdi,
ancak CFD ile doğrulanmış optimum geometri üretildiğini
kanıtlamadı.

Optimizasyon motorunun CFD çözücüsüne doğrudan
bağlanması gelecekteki geliştirmeler arasındadır.

## 5. İlk Lattice Boltzmann Çözücüsü

İki boyutlu D2Q9 BGK çözücüsü geliştirildi.

İlk uygulamada:

- Popülasyon başlatma.
- Pull streaming.
- BGK collision.
- Sabit katı yüzey bounce-back.
- Makroskobik alan çıkarımı.
- VTK alan çıktısı.
- Akış görselleştirme.

yetenekleri oluşturuldu.

Görsel olarak mantıklı sonuçlar ön kanıt olarak
değerlendirildi.

Fiziksel veya sayısal doğruluğun kanıtı kabul edilmedi.

## 6. Silindir Akış Deneyi

Deney yapılandırması:

- Grid: 1024 x 512.
- Silindir çapı: 64 lattice hücresi.
- Reynolds sayısı: 150.
- Giriş hızı: 0.06.
- Relaxation time: 0.5768.
- İterasyon: 60000.

Kaydedilen sonuçlar:

| Büyüklük | Sonuç |
|---|---:|
| Çalışma süresi | 57.3381 s |
| Performans | 548.628 MLUPS |
| Ortalama Cd | 1.506007 |
| Ortalama Cl | -0.011239 |
| Cl standart sapması | 0.409727 |
| Ön Strouhal tahmini | 0.21262 |

Alternatif girdap kopması gözlemlendi.

Sonuçlar eşdeğer bağımsız deneysel referanslarla
henüz doğrulanmadı.

İlgili commit: ec4c828.

## 7. CSV Serileştirme Hatası

İlk diagnostik çıktı uygulamalarından birinde
satır sonu karakterleri yanlış serileştirildi.

Kaçış karakterleri ve C++ çok karakterli literal
kullanımı CSV çıktısını bozdu.

Bozuk sayısal dizilerden birinde görülen 23662
değeri fiziksel bir ölçüm değil, serileştirme
hatasıyla ilişkiliydi.

Sonuçları:

- Diagnostik veriler normal şekilde okunamadı.
- Otomatik frekans analizi kesintiye uğradı.
- Mevcut çıktıların kurtarılması ve incelenmesi gerekti.

Serileştirme uygulaması düzeltildi.

Mühendislik dersi:

Ölçüm ve raporlama altyapısı hatalıysa doğru çalışan
bir hesaplama çekirdeği tek başına yeterli değildir.

Diagnostik çıktı bilimsel ölçüm cihazının bir parçasıdır.

## 8. NACA 0012 Rüzgar Tüneli

Simetrik NACA 0012 kanat profili sıfır hücum açısında
simüle edildi.

Yapılandırma:

- Grid: 2048 x 1024.
- Veter uzunluğu: 256 lattice hücresi.
- Reynolds sayısı: 1000.
- Giriş hızı: 0.06.
- İterasyon: 100000.
- Relaxation time: 0.54608.

Sonuçlar:

| Büyüklük | Sonuç |
|---|---:|
| Çalışma süresi | 138.49 s |
| Performans | 1514.3 MLUPS |
| Son Cd | 0.123540 |
| Son Cl | 0.0000367598 |
| Son pencere ortalama Cd | 0.12372307 |
| Son pencere ortalama Cl | 0.00001469 |
| Zamansal Cd sapması | %0.147059 |

Akış izi ve basınç alanlarında yaklaşık simetri
gözlemlendi.

Ön kaldırma simetrisi ve zamansal sapma kriterleri
başarıyla karşılandı.

Bu deney dahili bir referans oluşturdu.
Bağımsız aerodinamik doğrulama sağlamadı.

İlgili commit: 475a8ff.

## 9. Runtime Yapılandırma Refactoring

İlk CFD uygulaması derleme zamanında belirlenen
simülasyon parametrelerine dayanıyordu.

Bu durum sistematik parametre çalışmalarını
gereksiz şekilde zorlaştırıyordu.

Çözücü; grid, Reynolds sayısı, veter uzunluğu, hız,
hücum açısı, iterasyon sayısı ve çıktı aralıklarının
çalışma zamanında belirlenmesini sağlayacak şekilde
yeniden yapılandırıldı.

Eski ve yeni çözücü regresyon deneyinde karşılaştırıldı.

| Metrik | Sonuç |
|---|---:|
| Ortalama Cd bağıl farkı | %0.000037 |
| Ortalama Cl mutlak farkı | 0.000004115 |
| Cd RMSE | 0.000000888 |
| Cl RMSE | 0.000044949 |

Beş regresyon kriterinin tamamı karşılandı.

Runtime uygulaması kaydedilen tek çalıştırmalık
karşılaştırmada yaklaşık yüzde 3.69 daha yavaştı.

Performans farkının nedeni izole edilmedi.

İlgili commit: 48703c9.

## 10. Başarısız Grid Yakınsaması

Reynolds sayısı 1000 ve sıfır hücum açısında üç
farklı grid çözünürlüğü değerlendirildi.

| Grid | Veter | Ortalama Cd |
|---|---:|---:|
| 1024 x 512 | 128 | 0.124897429 |
| 2048 x 1024 | 256 | 0.123723120 |
| 4096 x 2048 | 512 | 0.122630200 |

Gözlemlenen yakınsama mertebesi yaklaşık 0.103624 oldu.

Gösterge niteliğindeki ince grid GCI değeri
yaklaşık yüzde 14.96 olarak hesaplandı.

Bu sonuç asimptotik grid yakınsamasının kabul
edilebilir bir gösterimi değildi.

Muhtemel etkenler:

- Eğrisel yüzeylerin basamaklı temsili.
- Basitleştirilmiş giriş ve çıkış koşulları.
- Grid seviyeleri arasında değişen relaxation time.
- Devam eden zamansal sapma.
- Sonlu hesaplama alanı etkileri.

Bu etkenler bağımsız olarak izole edilmedi.

Richardson ekstrapolasyonu tarihsel hesaplama olarak
saklandı, doğrulanmış referans olarak kabul edilmedi.

Mühendislik dersi:

Daha fazla lattice hücresi otomatik olarak daha
güvenilir bilimsel sonuç anlamına gelmez.

İlgili commit: 45e87c1.

## 11. Checkpoint ve Restart Altyapısı

Sürümlendirilmiş ikili checkpoint formatı geliştirildi.

Format aşağıdaki bilgileri içeriyordu:

- Dosya imzası.
- Format sürümü.
- Tamamlanan iterasyon sayısı.
- Simülasyon metadata bilgileri.
- Popülasyon sayısı.
- Ham FP32 popülasyon state bilgisi.
- FNV-1a bütünlük checksum değeri.

Bozuk, eksik, uyumsuz ve yanlış boyutlu checkpoint
dosyalarının reddedilmesi sağlandı.

Checkpoint değiştirme işlemi geçici dosya ve ardından
dosya sistemi rename işlemi kullanıyordu.

Bu yöntem elektrik kesintisine karşı tam dayanıklılık
sağlandığını kanıtlamaz.

Format native-endian yapıdadır ve eksiksiz çözücü
veya geometri uyumluluk parmak izi içermez.

İlgili commit: 3a301da.

## 12. Başarısız Restart Eşdeğerliği

4000 iterasyonluk kesintisiz referans simülasyonu,
2000. iterasyonda durdurulup yeniden başlatılan
simülasyonla karşılaştırıldı.

Son popülasyon checkpoint dosyaları byte düzeyinde
tamamen aynıydı.

Ancak aerodinamik kuvvet geçmişleri farklıydı.

| Büyüklük | Maksimum mutlak fark |
|---|---:|
| Fx | 5.848e-7 |
| Fy | 6.4373016322e-6 |
| Cd | 5.082e-6 |
| Cl | 5.5879354082e-5 |

Cl karşılaştırması seçilen regresyon toleransını
karşılayamadı.

Simülasyon state bilgisi tekrarlanabilirdi.
Kuvvet ölçümü ise tekrarlanabilir değildi.

Kuvvet hesabı sırası belirli olmayan FP32 atomik
toplama işlemleri kullanıyordu.

Kayan nokta toplamasının birleşme özelliğine sahip
olmaması farklı yuvarlama sonuçları oluşturabiliyordu.

Geliştirici notu:

Simülasyonun kendisi birebir aynıydı, ölçüm yapan
amına koduğumuzun mekanizması aynı değildi.

İlgili commit: 43a99df.

## 13. Deterministik Kuvvet Reduction

Atomik toplama, iki aşamalı sabit FP64 reduction
ile değiştirildi.

Tekrarlanan restart deneyinde:

- Byte düzeyinde aynı checkpoint dosyaları.
- Tamamen aynı aerodinamik kuvvet CSV dosyaları.
- Tamamen aynı prob CSV dosyaları.
- Sıfır farklı popülasyon biti.
- Sıfır popülasyon RMSE.

elde edildi.

Otomatik CUDA restart regresyon testi eklendi.

Sekiz CTest testinin tamamı başarılı oldu.

Deterministik uygulama kaydedilen tek çalıştırmalık
karşılaştırmada daha hızlıydı.

Performans iyileşmesinin büyüklüğü ve nedenini
belirlemek için kontrollü deney gereklidir.

İlgili commit: 8fc319c.

## 14. Kütle Korunumu Araştırması

Açık hesaplama alanındaki toplam akışkan kütlesinde
değişimler gözlemlendi.

Başlangıçta bu değişimlerin hangi sayısal işlemlerden
kaynaklandığı belirlenemiyordu.

Deterministik FP64 kütle diagnostik sistemi geliştirildi.

Kütle üç noktada ölçüldü:

1. Streaming ve collision öncesinde.
2. Streaming ve collision sonrasında.
3. Sınır koşullarının uygulanmasından sonra.

İlk deney pozitif birleşik streaming ve collision
katkıları ile negatif sınır koşulu katkıları gösterdi.

Açık sistemde toplam kütlenin değişmesi tek başına
korunum ihlali olarak değerlendirilmedi.

İlgili commit: a4a2a7d.

## 15. Collision Residual İzolasyonu

Collision çekirdeği gelen ve çıkan popülasyonların
toplamları arasındaki yerel farkı ölçecek şekilde
instrument edildi.

Seçilen deneyde örneklenen ortalama collision
kütle residual değeri:

+0.006941227056086

On örneğin tamamında collision residual pozitifti.

Bu durum yalnızca sıfır merkezli rastgele hatalar
yerine sistematik sayısal sapmaya işaret ediyordu.

Streaming katkısı çıkarma yoluyla tahmin edildi.
Bağımsız ve eksiksiz bir akı bütçesi ölçülmedi.

İlgili commit: 5c12d14.

## 16. FP32 Lattice Ağırlık Araştırması

Geleneksel FP32 lattice ağırlıkları FP64 aritmetiğiyle
toplandı.

Toplam değer:

1.00000000745058060

Tam olarak bir değildi.

Basitleştirilmiş ağırlık kaynaklı sapma tahmini:

0.007449312900156

Ölçülen ortalama collision residual:

0.006941227056086

Bu yakınlık FP64 ağırlık deneyinin yapılmasını sağladı.

FP64 ağırlıklar ortalama collision residual değerinin
mutlak büyüklüğünü yaklaşık yüzde 93.33 azalttı.

Ancak:

- Kalan residual sıfır değildi.
- Residual işareti negatife döndü.
- Kaydedilen performans düştü.
- Tür yükseltmesi başka hesaplamaları da etkiledi.
- Başlangıç ve giriş denge hesaplamaları değişti.

Dolayısıyla ağırlık temsil hatası tamamen izole
edilmiş değildi.

Ana çözücü bu deneysel uygulamayla değiştirilmedi.

İlgili commit: ced8e0b.

## 17. Periyodik Precision Laboratuvarı

Giriş, çıkış ve katı sınır etkilerini korunum
araştırmasından çıkarmak için bağımsız periyodik
deney laboratuvarı oluşturuldu.

Yapılandırma:

- Grid: 256 x 256.
- İterasyon: 20000.
- Her iki yönde periyodik sınırlar.
- Relaxation time: yaklaşık 0.52304.
- Sinüzoidal yoğunluk ve hız pertürbasyonları.

Altı collision varyantı değerlendirildi.

### Geleneksel FP32

Temel uygulamada sistematik kütle ve boylamsal
momentum sapmaları gözlemlendi.

### Mixed FP64 Weights

Kütle ve momentum sapmaları önemli ölçüde azaldı.

Ancak performans maliyeti oluştu ve korunum hataları
tamamen ortadan kalkmadı.

### Zero-Centered FP32

Kaydırılmış popülasyon temsili kütle sapmasını
çok büyük ölçüde azalttı.

Ancak boylamsal momentum sapması geleneksel FP32
uygulamasıyla karşılaştırılabilir seviyede kaldı.

Kısmi başarı, fakat eksiksiz korunum çözümü açısından
başarısız bir deneydi.

### Zero-Centered Mixed Precision

FP64 ağırlıklar boylamsal momentum korunumunu
iyileştirdi.

Ancak saf zero-centered FP32 uygulamasına göre
kütle sapması arttı.

Bir korunan büyüklüğün iyileştirilmesi diğer bütün
büyüklüklerin otomatik olarak iyileşmesini sağlamadı.

### Zero-Centered FP64 Computation

FP64 collision hesaplaması ve FP32 popülasyon
depolaması çok daha hassas bir referans oluşturdu.

Ancak performans önemli ölçüde düştü.

Uygulama performans odaklı çözüm olarak değil,
sayısal referans olarak saklandı.

İlgili commitler:

- f41d6a0
- 3caac5d
- 1ecf559

## 18. Conservative FP32 Collision Operatörü

Zero-centered FP32 collision operatörüne yerel
residual düzeltmesi eklendi.

Düzeltmenin hedefleri:

- Sıfırıncı moment korunumu.
- X momentum korunumu.
- Y momentum korunumu.

Düzeltme ayrıca kesin aritmetikte geçici collision
sonrası dağılımın ikinci ham momentini korur.

FP64 collision hesaplaması gerektirmez.

Aşağıdaki tablo periyodik deneyde örneklenen
maksimum mutlak sapmaları göstermektedir.

| Model | Kütle | X momentum | Y momentum |
|---|---:|---:|---:|
| Geleneksel FP32 | 18.6389524 | 0.7502620 | 5.69919e-4 |
| Mixed FP64 weights | 0.0583028 | 0.0040494 | 2.50533e-4 |
| Zero-centered FP32 | 1.34881e-4 | 0.7516657 | 2.93610e-5 |
| Zero-centered mixed | 9.56466e-4 | 0.0058655 | 3.99928e-5 |
| Zero-centered FP64 compute | 3.14411e-5 | 3.24906e-5 | 0 |
| Conservative FP32 | 2.22581e-5 | 2.60113e-5 | 3.71129e-6 |

Geleneksel FP32 uygulamasına kıyasla maksimum
örneklenen sapmalar yaklaşık olarak:

- Kütlede 837403 kat.
- X momentumunda 28844 kat.
- Y momentumunda 154 kat.

azaltıldı.

Seçilen 1e-4 ön kabul eşiği üç büyüklük için de
karşılandı.

Kaydedilen performans:

- FP64 hesaplama referansı: 400.7755 MLUPS.
- Conservative FP32: 1245.1474 MLUPS.

Conservative varyant bu özel karşılaştırmada
yaklaşık 3.11 kat daha hızlıydı.

Bu sonuç genel ve kontrollü bir performans garantisi
değildir.

Koşulsuz kararlılık, popülasyon pozitifliği veya
fiziksel doğruluk henüz kanıtlanmamıştır.

Operatör deneysel aşamadadır.

## 19. Tarihî Commit

Commit: 7fdc8a1

Orijinal commit mesajı:

> Sonunda şu amına koduğumun kütle ve momentum korunumu problemini çözdük

Bu commit, birkaç başarısız veya eksik yaklaşımın
ardından periyodik korunum deneyinin ön kabul
kriterlerini karşılamasını kayıt altına alır.

Orijinal commit ve Git geçmişi bilinçli olarak
korunmaktadır.

Milestone etiketi: milestone/conservative-fp32.

Kullanılan dil geliştiricinin yaşadığı hayal
kırıklığını ve sonunda duyduğu mutluluğu yansıtır.

Ana CFD çözücüsündeki bütün korunum problemlerinin
çözüldüğü anlamına gelmez.

## 20. Deneysel Geçmişin Korunması

FP64 lattice ağırlık araştırması ana çözücüyü
değiştirmeden temel geliştirme geçmişine dahil edildi.

İlgili commit: 7ae6904.

Başarısız deneyler ve reddedilen yaklaşımlar,
sonraki mühendislik kararlarına kanıt oluşturdukları
için korunmaktadır.

Repository geçmişi mühendislik kaydının bir parçasıdır.

## 21. Çözülmemiş Problemler

Aşağıdaki çalışmalar henüz tamamlanmamıştır:

- Parametreler arasında conservative collision sağlamlığı.
- Uzun süreli sayısal kararlılık.
- Bağımsız analitik ve deneysel doğrulama.
- Eksiksiz açık sınır kütle akısı bütçesi.
- Eğrisel yüzey sınır koşullarının iyileştirilmesi.
- Asimptotik grid yakınsamasının gösterilmesi.
- Conservative operatörün ana çözücüye entegrasyonu.
- Kaydırılmış popülasyon checkpoint uyumluluğu.
- Kontrollü performans benchmark çalışmaları.
- Doğrudan CFD tabanlı tasarım optimizasyonu.

## 22. Mühendislik İlkeleri

GENESIS aşağıdaki geliştirme ilkelerini benimser:

1. Korunum varsayılmaz, ölçülür.
2. Görsel tutarlılık fiziksel doğrulama değildir.
3. Sayısal başarısızlıklar belgelenir.
4. Performans yanlış sonuçları gizlememelidir.
5. Tekrarlanabilirlik ölçüm altyapısını da kapsar.
6. Deneysel başarı olduğundan büyük gösterilmez.
7. Başarısızlıkları gizlemek için Git geçmişi değiştirilmez.

Bu belge bilinen temel mühendislik olaylarını kaydeder.
Her geliştirme işleminin eksiksiz konuşma dökümü değildir.

Ham doğrulama kayıtları ve Git geçmişi ek tarihsel
kanıtlar sağlamaktadır.

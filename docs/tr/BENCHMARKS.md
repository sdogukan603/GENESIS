# GENESIS Performans Raporu

## 1. Benchmark Kapsamı

Bu belge GENESIS geliştirme sürecinde elde edilen
tarihsel performans ölçümlerini kayıt altına alır.

Sonuçlar kontrollü ve bağımsız olarak tekrarlanmış
benchmarklar değil, geliştirme ölçümleridir.

Performans ölçümleri sayısal doğruluk ve korunum
sonuçlarıyla birlikte değerlendirilmelidir.

## 2. Donanım ve Yazılım Ortamı

| Bileşen | Özellik |
|---|---|
| GPU | NVIDIA GeForce RTX 4060 Laptop |
| GPU belleği | 8 GB |
| GPU mimarisi | Ada Lovelace |
| CUDA mimari hedefi | SM 89 |
| CUDA derleyicisi | 13.2.86 |
| İşletim ortamı | WSL2 üzerinde Ubuntu |
| Host dili | C++20 |
| Device dili | CUDA C++17 |
| Popülasyon depolaması | FP32 |

Ölçümler tüketici sınıfı dizüstü bilgisayar
donanımında gerçekleştirilmiştir.

GPU güç tüketimi, saat frekansları, kullanım oranı,
bellek bant genişliği ve ortam sıcaklığı her deney
için sistematik olarak kaydedilmemiştir.

## 3. Performans Metriği

Temel performans metriği MLUPS değeridir.

MLUPS saniyede milyon lattice güncellemesini ifade eder.

$$
MLUPS=\frac{N_xN_yN_{\mathrm{steps}}}{10^6t}
$$

Metrik, uygun durumlarda katı hücreler dahil olmak
üzere hesaplama alanındaki lattice hücrelerini sayar.

Saniyedeki kayan nokta işlem sayısını veya gerçek
saniye başına simüle edilen fiziksel süreyi ifade etmez.

Kaydedilen süreler ölçüm bölgeleri içerisindeki
deneye özgü diagnostik ve çıktı maliyetlerini içerir.

## 4. Tarihsel CFD Ölçümleri

| Deney | Grid | İterasyon | Süre (s) | MLUPS |
|---|---|---:|---:|---:|
| Silindir akışı | 1024 x 512 | 60000 | 57.3381 | 548.628 |
| Orijinal rüzgar tüneli | 2048 x 1024 | 100000 | 138.49 | 1514.300 |
| Runtime çözücü regresyonu | 2048 x 1024 | 100000 | 143.801 | 1458.370 |
| Kaba grid | 1024 x 512 | 50000 | 32.9952 | 794.491 |
| İnce grid | 4096 x 2048 | 200000 | 718.81 | 2334.030 |

Ölçümler farklı geliştirme aşamalarında elde edilmiştir.

Diagnostik sıklığı, alan çıktısı sıklığı ve çözücü
uygulaması bazı deneyler arasında farklıdır.

Tablo kontrollü kernel verimliliği karşılaştırması
olarak değerlendirilmemelidir.

## 5. İnce Grid Hesaplama Yükü

Kaydedilen en büyük grid:

    4096 * 2048 = 8388608 lattice hücresi

Simülasyon 200000 iterasyon gerçekleştirmiştir.

Toplam nominal lattice güncellemesi:

    8388608 * 200000
    = 1677721600000

Yaklaşık 1.678 trilyon lattice güncellemesi.

Kaydedilen çalışma süresi:

    718.81 saniye

Kaydedilen performans:

    2334.03 MLUPS

Bu değer saniyede yaklaşık 2.334 milyar nominal
lattice güncellemesine karşılık gelir.

Deney yeterli asimptotik grid yakınsaması sağlamamıştır.

Yüksek hesaplama performansı sayısal doğruluk
problemlerini çözmemiştir.

## 6. Runtime Yapılandırma Maliyeti

Orijinal ve runtime yapılandırılabilir rüzgar
tüneli uygulamaları karşılaştırıldı.

| Uygulama | Süre (s) | MLUPS |
|---|---:|---:|
| Orijinal | 138.49 | 1514.30 |
| Runtime yapılandırılabilir | 143.801 | 1458.37 |

Kaydedilen performans düşüşü yaklaşık yüzde 3.69 oldu.

Farkın nedeni izole edilmedi.

Muhtemel etkenler derleyici optimizasyonu, runtime
indeksleme, diagnostik maliyetleri ve GPU çalışma
koşullarıdır.

Bunlar kanıtlanmış nedenler değil, hipotezlerdir.

## 7. Deterministik Kuvvet Reduction

4000 iterasyonluk tarihsel restart referans deneyi,
FP32 atomik kuvvet toplaması değiştirilmeden önce
ve değiştirildikten sonra çalıştırıldı.

| Uygulama | Süre (s) | MLUPS |
|---|---:|---:|
| Atomik FP32 kuvvet toplama | 2.67179 | 196.231 |
| Deterministik FP64 reduction | 2.22498 | 235.637 |

Kaydedilen performans artışı yaklaşık yüzde 20.08 oldu.

Deterministik uygulama restart regresyonunda tamamen
aynı kuvvet geçmişlerini de elde etti.

Performans sonucu tekil kayıtlı çalıştırmalara dayanır.

Genel bir yüzde 20 hızlanma garantisi değildir.

## 8. Kütle Diagnostik Maliyeti

Kütle diagnostik deneylerinin yapılandırması:

- Grid: 1024 x 512.
- Veter: 128.
- Reynolds sayısı: 1000.
- İterasyon: 10000.

| Deney | Süre (s) | MLUPS |
|---|---:|---:|
| İlk kütle diagnostikleri | 6.28606 | 834.049 |
| Collision residual diagnostikleri | 7.17758 | 730.452 |
| FP64 lattice ağırlık deneyi | Burada raporlanmadı | 630.015 |

Collision residual uygulaması ek aritmetik
işlemler ve GPU bellek depolaması gerektirir.

FP64 ağırlık deneyi aritmetik tür yükseltmesi
nedeniyle çift hassasiyetli işlemler oluşturur.

Tek tek işlemlerin bağımsız performans maliyetleri
izole edilmemiştir.

## 9. Precision Laboratuvarı Yapılandırması

Periyodik precision laboratuvarı:

- Grid: 256 x 256.
- Model başına iterasyon: 20000.
- FP32 popülasyon depolaması.
- Her iki yönde periyodik sınırlar.
- Her 1000 iterasyonda diagnostik örnekleme.
- Altı collision varyantı.

Her modelin nominal lattice güncelleme sayısı:

    256 * 256 * 20000
    = 1310720000

Altı modelin toplam nominal lattice güncellemesi:

    7864320000

## 10. Precision Laboratuvarı Sonuçları

Altı modelli deneyde kaydedilen performans değerleri:

| Model | MLUPS |
|---|---:|
| Geleneksel FP32 | 1120.5063 |
| Mixed FP64 weights | 883.5321 |
| Zero-centered FP32 | 944.1893 |
| Zero-centered mixed precision | 989.3929 |
| Zero-centered FP64 computation | 400.7755 |
| Zero-centered conservative FP32 | 1245.1474 |

Bunlar tarihsel tek çalıştırmalık ölçümlerdir.

Diagnostik maliyetlerini içerir ve yürütme sırası
ile GPU çalışma koşullarından etkilenebilir.

## 11. Performans ve Korunum

Performans, maksimum mutlak örneklenen korunum
sapmalarıyla birlikte değerlendirilmelidir.

| Model | MLUPS | Kütle sapması | X momentum sapması | Y momentum sapması |
|---|---:|---:|---:|---:|
| Geleneksel FP32 | 1120.5063 | 18.6389524 | 0.7502620 | 5.69919e-4 |
| Mixed FP64 weights | 883.5321 | 0.0583028 | 0.0040494 | 2.50533e-4 |
| Zero-centered FP32 | 944.1893 | 1.34881e-4 | 0.7516657 | 2.93610e-5 |
| Zero-centered mixed | 989.3929 | 9.56466e-4 | 0.0058655 | 3.99928e-5 |
| FP64 computation | 400.7755 | 3.14411e-5 | 3.24906e-5 | 0 |
| Conservative FP32 | 1245.1474 | 2.22581e-5 | 2.60113e-5 | 3.71129e-6 |

Conservative FP32 varyantı üç ön korunum
kriterinin tamamını karşılamıştır.

Ayrıca bu özel altı modelli deneyde en yüksek
performans değerini kaydetmiştir.

FP64 hesaplama varyantı örneklenen değerlerde
Y momentumunu daha iyi korumuştur.

Evrensel üstünlük iddiasında bulunulmamaktadır.

## 12. Conservative FP32 Hızlanması

FP64 hesaplama referansına göre:

$$
S=\frac{1245.1474}{400.7755}\approx3.107
$$

Conservative FP32 uygulaması yaklaşık 3.11 kat
performans kaydetmiştir.

Geleneksel FP32 uygulamasına göre:

$$
S=\frac{1245.1474}{1120.5063}\approx1.111
$$

Kaydedilen performans yaklaşık yüzde 11.12
daha yüksektir.

Bu karşılaştırma ön niteliktedir.

Ölçülen farkı açıklamak için derleyici komut
zamanlaması, register kullanımı, occupancy ve
bellek davranışı henüz profillenmemiştir.

## 13. Teorik Popülasyon Bellek Trafiği

Geleneksel iki tamponlu D2Q9 güncellemesi dokuz
FP32 popülasyon okur ve dokuz FP32 popülasyon yazar.

Nominal popülasyon trafiği:

    9 * 4 + 9 * 4 = 72 byte/güncelleme

2334.03 MLUPS seviyesinde bu değer yaklaşık

    168.05 GB/s

nominal popülasyon trafiğine karşılık gelir.

Bu analitik trafik tahminidir.
Ölçülmüş DRAM bant genişliği değildir.

Cache kullanımı, katı hücre işlemleri, yardımcı
bellek operasyonları ve donanım transferleri
gerçek bellek trafiğini etkiler.

Ölçülmüş bellek bant genişliği veya donanım
verimliliği iddiasında bulunulmamaktadır.

## 14. Termal Gözlemler

Orijinal NACA 0012 rüzgar tüneli deneyinde
GPU sıcaklığı yaklaşık 67 ile 69 C arasındaydı.

İnce grid deneyinde kaydedilen gözlemlerde
yaklaşık 80 ile 81 C seviyelerine ulaşıldı.

Bu deneylerde thermal guard acil durdurma
raporlamadı.

Sıcaklık gözlemleri kontrollü termal
karakterizasyon değildir.

GPU throttling gerçekleşmediğini kanıtlamaz.

## 15. Benchmark Metodolojisi Sınırlamaları

Tarihsel ölçümler eksiksiz kontrollü benchmark
protokolüne sahip değildir.

Bilinen eksiklikler:

- Sistematik warm-up prosedürü yok.
- Sabit GPU saat frekansı yapılandırması yok.
- Rastgele model yürütme sırası yok.
- Tekrarlı ölçüm güven aralıkları yok.
- Eksiksiz GPU güç ölçümleri yok.
- Kernel seviyesinde süre ayrıştırması yok.
- Ölçülmüş DRAM bant genişliği yok.
- Occupancy ve register profillemesi yok.
- Bağımsız donanım tekrarı yok.
- Farklı diagnostik ve çıktı sıklıkları mevcut.

Tarihsel performans değerleri karşılaştırılırken
bu sınırlamalar dikkate alınmalıdır.

## 16. Gelecek Benchmark Protokolü

Gelecekteki kontrollü benchmarklar şunları içermelidir:

1. Sabit simülasyon yapılandırmaları.
2. Açıkça tanımlanmış warm-up çalıştırmaları.
3. Birden fazla ölçüm tekrarı.
4. Rastgele veya dengelenmiş yürütme sırası.
5. Medyan, minimum ve maksimum performans.
6. Çalışma süresi değişkenliğinin raporlanması.
7. CUDA event tabanlı kernel süre ölçümü.
8. Ayrı uçtan uca süre ölçümü.
9. GPU sıcaklık, frekans ve güç kayıtları.
10. Nsight Compute ve Nsight Systems profillemesi.
11. Sayısal eşdeğerlik ve korunum kontrolleri.
12. Derleyici ve donanım yapılandırma kayıtları.

Performans iyileştirmeleri yalnızca ilgili doğruluk
gereksinimleri karşılanmaya devam ediyorsa
kabul edilmelidir.

## 17. Kanıtlar

Tarihsel sayısal kanıtlar şu dosyalarda korunmaktadır:

- validation/grid_convergence_baseline.txt
- validation/restart_baseline.txt
- validation/mass_budget_v1.csv
- validation/mass_budget_v2.csv
- validation/mass_budget_fp64_weights.csv
- validation/precision_lab_v4.csv

İlgili uygulamalar:

- src/physics/runtime_solver.cu
- experiments/lbm_precision.cu

Bütün tarihsel süre ölçümleri makine tarafından
okunabilir doğrulama dosyalarında bulunmamaktadır.

Bazı ölçümler kayıtlı geliştirme terminal
çıktılarından alınmıştır.

Bu rapor bağımsız olarak sertifikalandırılmış
bir benchmark yayını olarak değerlendirilmemelidir.

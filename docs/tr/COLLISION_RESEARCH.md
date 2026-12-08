# Collision Korunum Araştırması

Tarih: 2026-12-08

Durum: Deneysel periyodik alan doğrulaması.
Üretim CFD entegrasyonu henüz tamamlanmadı.

## Amaç

FP32 popülasyon depolaması kullanan sıfır merkezli
D2Q9 BGK Lattice Boltzmann collision operatörlerinde
biriken kütle ve momentum hatalarını araştırmak.

## Deney yapılandırması

- Grid: 256 x 256
- Sınır koşulları: tamamen periyodik
- Tam deney başına iterasyon: 12000
- Örnekleme aralığı: 500 iterasyon
- Shear-wave uzamsal modu: 4
- GPU: NVIDIA GeForce RTX 4060 Laptop GPU
- Hedef mimari: SM 89

Analitik hız alanı:

    ux(y,t) = A0 sin(k y) exp(-nu k^2 t)
    uy(y,t) = 0

Burada:

    k = 2 pi * 4 / 256
    nu = (tau - 0.5) / 3

Etkin viskozite hesabında FP32 olarak temsil edilen
relaxation parametresi kullanılmıştır.

| Deney | Tau | Başlangıç genliği |
|---|---:|---:|
| Baseline | 0.52304 | 0.02 |
| Reversed | 0.52304 | -0.02 |
| High amplitude | 0.52304 | 0.05 |
| Medium tau | 0.55 | 0.02 |
| Low tau | 0.51 | 0.02 |
| High tau | 0.60 | 0.02 |

## Matematiksel temeller

Sıfır merkezli popülasyonlar:

    gi = fi - wi

Birim referans yoğunluğu için:

    rho = 1 + sum(gi)
    rho * u = sum(ci * gi)

Collision residual değerleri:

    rM = sum(gi_before - gi_after)
    rP = sum(ci * (gi_before - gi_after))

Bu residual değerleri korunan sıfırıncı ve birinci
momentlerdeki sayısal ihlalleri ölçer.

İlk konservatif düzeltme momentum residualını karşıt
eksenel popülasyonlara dağıtır.

Kesin aritmetikte dengeli eksenel düzeltmeler geçici
ikinci ham momentleri korur. FP32 yuvarlaması hedeflenen
popülasyon transferlerinin gerçekleşmesini engelleyebilir.

Pairwise hesaplama matematiksel momentleri değiştirmeden
floating-point toplama sırasını değiştirir.

Adaptif algoritma alternatif popülasyon transferlerini
FP32 yuvarlamasından sonra değerlendirir. Herhangi bir
mutlak korunum residualını artıran veya pozitif olmayan
fiziksel popülasyon üreten adayları reddeder.

Leksikografik seçim hedefi:

    (abs(rPx), abs(rPy), abs(rM))

En fazla iki adaptif geçiş uygulanır.

Bazı aday transferleri ikinci ham momentleri değiştirir.
Yöntem bütün yüksek dereceli momentlerin korunmasını
garanti etmez.

## Kabul kriterleri

Bunlar projeye özgü ön doğrulama hedefleridir.
Evrensel CFD doğruluk standartları değildir.

- Viskozite bağıl hatası <= yüzde 1
- Normalize hız L2 hatası <= 0.01
- Örneklenen durumlarda pozitif fiziksel popülasyon
- Sonlu diagnostik değerler
- Örneklenen maksimum mutlak global kütle ve momentum
  sapması <= 1e-4 lattice birimi

## Sonuçlar

| Mode | Açıklama | Fizik | Birleşik | Medyan MLUPS |
|---|---|---:|---:|---:|
| 4 | FP64 hesaplama, FP32 depolama | 6/6 | 1/6 | 617.147 |
| 5 | Conservative FP32 | 6/6 | 1/6 | 6064.267 |
| 6 | Pairwise residual FP32 | 6/6 | 3/6 | 5031.076 |
| 7 | Pairwise full FP32 | 6/6 | 4/6 | 4894.089 |
| 8 | Tek FP64 residual geçişi | 6/6 | 4/6 | 1732.117 |
| 9 | Çift FP64 residual geçişi | 6/6 | 5/6 | 1157.177 |
| 10 | Adaptif düzeltme | 6/6 | 6/6 | 71.739 |

Mode 10 için en kötü örneklenen sonuçlar:

- Kütle sapması: 1.094301114790e-5
- X momentum sapması: 5.604513040680e-5
- Y momentum sapması: 1.946777047124e-6
- Viskozite bağıl hatası: yüzde 0.08021755063305
- Normalize L2: 8.033759012131e-4

## Başarısız yaklaşımların araştırılması

İlk FP32 düzeltmesi korunum hedefini tutarlı biçimde
karşılayamamıştır.

Pairwise toplama bazı yapılandırmaları iyileştirmiş,
ancak yüksek genlikli momentum problemi devam etmiştir.

Çift FP64 residual geçişi kütle korunumunu iyileştirirken
tek geçişli yönteme göre yüksek genlikli X momentum
sapmasını artırmıştır.

Hücre bazlı diagnostikler global işaretli toplam sıfır
olduğunda bile yerel residual değerlerinin sıfırdan farklı
olabildiğini göstermiştir.

CPU quantization çalışması yüksek genlikli Mode 9
simülasyonundan 2816 hücre-zaman örneğini incelemiştir.

Ek eksenel düzeltme örneklerin yüzde 92.1875'inde
popülasyon değerlerinin hiçbirini değiştirememiştir.

Diyagonal düzeltme mutlak X momentum residual toplamını
yaklaşık yüzde 57.85 azaltmış ancak kütle ve Y momentum
residual toplamlarını artırmıştır.

Adaptif düzeltmenin örneklenen mutlak residual
toplamlarındaki azalma oranları:

- Kütle: yüzde 24.933452
- X momentum: yüzde 63.632361
- Y momentum: yüzde 0.139493

CPU adaptif kabul kuralında hiçbir örneklenen yerel
korunum residualı artmamıştır.

Ölçülen maksimum ikinci ham moment perturbasyonu
1.862645149231e-9 değerindedir.

Bulgular yuvarlama çözünürlüğü hipotezini destekler,
ancak eksiksiz bir hata modeli oluşturmaz.

Kaynak dönüşümü sırasında metin eşleştirme hataları
yaşanmıştır. Başarısız patch sonrasında desteklenmeyen
komut ve eksik CSV hataları oluşmuştur.
Başarılı deneylerden önce patch düzeltilmiştir.

## Performans sınırlamaları

Benchmark 100 warmup iterasyonu, 1000 ölçülen iterasyon,
üç tekrar ve CUDA event zamanlaması kullanmıştır.

Mode 10 throughput değeri bu benchmarkta Mode 5'in
yaklaşık 1/84.53'ü seviyesinde kalmıştır.

Küçük grid, önbellek davranışı, frekans değişkenliği,
kernel başlatma maliyeti ve sınırlı tekrar sayısı
ölçümlerin yorumlanmasını sınırlar.

Benchmark büyük ölçekli üretim CFD performansını
temsil etmez.

## Çözülmemiş problemler

- Tam yerel korunum garanti edilmemektedir.
- Test edilen sürenin ötesinde global korunum bilinmemektedir.
- Eşit skorlu adayların seçim sırası yansıma simetrisini bozabilir.
- Periyodik sinüs dalgasının işaretini değiştirmek yarım
  dalga boyu kadar uzamsal ötelemeye de eşdeğerdir.
- Raporlanan işaret tersleme toplamı tek başına yansıma
  simetrisinin veya ihlalinin bağımsız kanıtı değildir.
- CPU ve GPU aday seçiminin bit düzeyinde eşitliği kanıtlanmamıştır.
- Her iterasyonda popülasyon pozitifliği doğrulanmamıştır.
- Aerodinamik kuvvet doğruluğuna etkiler bilinmemektedir.
- Açık ve eğrisel katı sınırlar henüz doğrulanmamıştır.
- Checkpoint uyumluluğu için sıfır merkezli popülasyon
  temsili açık metadata gerektirir.
- Bağımsız doğrulama ve grid yakınsaması gereklidir.

## Mühendislik kararı

Mevcut runtime solver varsayılan olarak korunacaktır.

Hızlı deneysel operatörler ve yüksek korunum hassasiyetli
Mode 10 araştırma seçeneği olarak saklanacaktır.

Bu sonuçlar tek başına herhangi bir deneysel operatörü
varsayılan üretim CFD operatörü olarak onaylamaz.

Yenilik, endüstriyel kullanıma hazır olma veya evrensel
korunum garantisi iddiasında bulunulmamaktadır.

## Tekrarlanabilirlik

Arşivlenen veriler:

- validation/shear_sweep_v1/
- validation/shear_pairwise_v1/
- validation/shear_refinement_v1/
- validation/shear_adaptive_v1/
- validation/collision_audit_v1/
- validation/collision_benchmark_v1/

Repository kökünden nihai analiz:

    python3 scripts/analyze_collision_final.py

Her arşivlenmiş veri kümesi bir SHA256 manifesti içerir.

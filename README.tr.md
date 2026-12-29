# GENESIS

**CUDA Hızlandırmalı Hesaplamalı Akışkanlar Dinamiği ve Mühendislik Tasarımı Araştırma Motoru**

![Durum](https://img.shields.io/badge/status-experimental-orange)
![Sürüm](https://img.shields.io/badge/version-0.1.0--alpha-blue)
[![Lisans](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

[English documentation](README.md)

## Genel bakış

GENESIS, GPU hızlandırmalı hesaplamalı akışkanlar dinamiği, aerodinamik analiz, sayısal korunum, deterministik hesaplama ve mühendislik tasarımı optimizasyonuna odaklanan bağımsız bir araştırma projesidir. Sayısal şeffaflık, tekrarlanabilirlik ve mühendislik kararlarının belgelenmesi temel önceliklerdir. Henüz endüstriyel kullanıma yönelik doğrulanmış bir CFD paketi değildir.

## Mevcut yetenekler

- CUDA tabanlı iki boyutlu D2Q9 BGK Lattice Boltzmann çözücüsü.
- Parametrik NACA dört basamaklı kanat profili geometrisi ve sanal rüzgâr tüneli.
- Momentum exchange yöntemiyle aerodinamik kuvvet hesabı.
- Çalışma zamanında yapılandırılabilir simülasyon parametreleri.
- Deterministik FP64 kuvvet indirgeme algoritması.
- Sürümlendirilmiş ikili checkpoint/restart ve bütünlük kontrolü.
- GPU sıcaklık takibi, kütle bütçesi ve collision residual analizi.
- VTK çıktıları ve Python görselleştirmeleri.
- GPU hızlandırmalı analitik surrogate tabanlı evrimsel optimizasyon.
- Deneysel sayısal hassasiyet laboratuvarı.
- Otomatik birim, entegrasyon ve regresyon testleri.

## Sayısal korunum araştırması

256 × 256 periyodik grid üzerinde 20.000 iterasyon boyunca altı collision formülasyonu karşılaştırılmıştır. Örneklenen maksimum mutlak sapmalar:

| Metrik | Geleneksel FP32 | Conservative FP32 |
|---|---:|---:|
| Kütle | 18.638952 | 2.225806e-5 |
| X momentumu | 0.750262 | 2.601126e-5 |
| Y momentumu | 5.699191e-4 | 3.711286e-6 |

Gözlemlenen azalma sırasıyla yaklaşık 837.403, 28.844 ve 154 kattır. Deneysel operatör aynı deney serisinde FP64 hesaplama referansının yaklaşık 3,11 katı işlem hızına ulaşmıştır. Bu sonuçlar test edilen koşullara özgüdür; genel fiziksel doğruluğu veya kararlılığı kanıtlamaz. Operatör henüz ana CFD çözücüsüne entegre edilmemiştir.

Ham veriler: [V1](validation/precision_lab_v1.csv), [V2](validation/precision_lab_v2.csv), [V3](validation/precision_lab_v3.csv), [V4](validation/precision_lab_v4.csv).

## Deterministik checkpoint/restart

Kontrollü deneyde kesintisiz ve yeniden başlatılan simülasyonların son popülasyonları, checkpoint SHA-256 değerleri, örneklenen kuvvet ve prob kayıtları birebir eşleşmiştir. Sonuç test edilen donanım, yürütülebilir dosya ve yapılandırma için geçerlidir. [Doğrulama kaydı](validation/deterministic_restart.txt).

## Grid yakınsaması

NACA 0012, Reynolds sayısı 1000, sıfır hücum açısı:

| Grid | Veter uzunluğu | Ortalama Cd |
|---|---:|---:|
| 1024 × 512 | 128 | 0.124897429 |
| 2048 × 1024 | 256 | 0.123723120 |
| 4096 × 2048 | 512 | 0.122630200 |

Gözlemlenen yakınsama mertebesi 0.103624'tür. Asimptotik yakınsama kanıtlanmamıştır. Relaxation time grid seviyeleri arasında değişmektedir. Bağımsız fiziksel doğrulama gereklidir. [Deney kaydı](validation/grid_convergence_baseline.txt).

## Performans

Geliştirme ortamı: NVIDIA GeForce RTX 4060 Laptop GPU, 8 GB GPU belleği, SM 89, WSL2.

| Deney | Grid | MLUPS |
|---|---:|---:|
| Silindir akışı | 1024 × 512 | 548.63 |
| NACA 0012 rüzgâr tüneli | 2048 × 1024 | 1514.30 |
| Runtime solver regresyonu | 2048 × 1024 | 1458.37 |
| İnce grid deneyi | 4096 × 2048 | 2334.03 |

MLUPS saniyede milyon lattice güncellemesidir. Bunlar diagnostik maliyetlerini içeren tarihsel tek çalıştırma ölçümleridir; standartlaştırılmış donanımlar arası benchmark değildir.

## Gereksinimler

- CMake 3.28 veya üzeri.
- SM 89 destekleyen CUDA Toolkit, uyumlu NVIDIA GPU ve sürücü.
- C++20 host derleyicisi ve CUDA C++17 desteği.
- Python 3, Linux veya WSL2 ve PATH üzerinden erişilebilir `nvidia-smi`.

Varsayılan derleme hedefi SM 89'dur. Diğer GPU mimarileri doğrulanmamıştır.

## Derleme ve test

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j 4
ctest --test-dir build --output-on-failure
```

Geliştirme ortamında sekiz otomatik testin tamamı başarılı olmuştur.

## CFD simülasyonu

```bash
./build/genesis_cfd --nx 2048 --ny 1024 --chord 256 \
    --re 1000 --velocity 0.06 --aoa 0 --steps 100000 \
    --output output/example
./build/genesis_cfd --help
```

## Sayısal hassasiyet laboratuvarı

```bash
./build/genesis_precision_lab
```

Sonuçlar `output/precision_lab/conservation.csv` dosyasına yazılır.

## Evrimsel optimizasyon

```bash
mkdir -p output
./build/genesis_optimize
```

Optimizasyon motoru ince kanat profili teorisi, sonlu açıklık düzeltmeleri ve yaklaşık sürükleme modellerine dayalı analitik bir surrogate kullanır. Aday geometriler henüz CFD çözücüsüyle değerlendirilmemektedir.

## Python bağımlılıkları

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

## Repository yapısı

```text
experiments/   Sayısal araştırma deneyleri
include/       Ortak C++ ve CUDA bileşenleri
src/           Geometri, fizik ve optimizasyon
scripts/       Analiz ve görselleştirme
tests/         Otomatik doğrulama testleri
validation/    Ham deney ve doğrulama kayıtları
docs/          Teknik dokümantasyon
output/        Yerel simülasyon çıktıları
```

## Bilinen sınırlamalar

- İki boyutlu, düşük Mach sayılı, zayıf sıkıştırılabilir D2Q9 BGK formülasyonu.
- Eğrisel katı sınırların basamaklı temsili ve basitleştirilmiş giriş/çıkış koşulları.
- Ana çözücüde azaltılmış ancak giderilmemiş collision sapması ve eksik kümülatif kütle akısı muhasebesi.
- Kanıtlanmamış asimptotik grid yakınsaması ve bağımsız fiziksel doğrulama eksikliği.
- Üç boyutlu türbülans modeli ve CFD ile bütünleşik tasarım optimizasyonu bulunmamaktadır.
- Platformlar arası deterministik hesaplama garantisi yoktur.

## Mühendislik felsefesi

Görsel olarak ikna edici bir akış alanı fiziksel doğruluğun kanıtı değildir. Sayısal hatalar, reddedilen hipotezler, başarısız deneyler ve performans kayıpları mühendislik geçmişinin parçasıdır. GENESIS bu geçmişi ve deneysel branch'leri korur.

## Proje durumu

Erken aşamada bağımsız araştırma yazılımıdır. Herhangi bir kuruluşla resmî bağlantısı bulunmamaktadır.

## Geliştirici

Doğukan Şahin · [sdogukan603](https://github.com/sdogukan603)

## Lisans

Copyright 2026 Doğukan Şahin.

GENESIS, [Apache License 2.0](LICENSE) kapsamında lisanslanmıştır. Ek bildirimler için [NOTICE](NOTICE) dosyasına bakınız.

## Bilimsel Kaynaklar

[Bilimsel ve teknik kaynaklar](docs/tr/REFERENCES.md)

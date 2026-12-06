# GENESIS Yazılım Mimarisi

## 1. Mimari Genel Bakış

GENESIS, hesaplamalı akışkanlar dinamiği ve aerodinamik
tasarım optimizasyonu için geliştirilen modüler,
CUDA hızlandırmalı bir araştırma motorudur.

Mimari aşağıdaki sorumlulukları birbirinden ayırır:

- Host tarafında simülasyon yönetimi.
- GPU üzerinde sayısal hesaplama.
- Parametrik geometri üretimi.
- Evrimsel tasarım optimizasyonu.
- Sayısal diagnostik işlemleri.
- Checkpoint saklama.
- Bilimsel görselleştirme.
- Deneysel sayısal yöntemler.

CFD çözücüsü ve evrimsel optimizasyon motoru şu anda
bağımsız hesaplama bileşenleridir.

Doğrudan CFD tabanlı optimizasyon henüz uygulanmamıştır.

## 2. Teknoloji Yığını

| Bileşen | Teknoloji |
|---|---|
| Host programlama | C++20 |
| GPU programlama | CUDA C++17 |
| Derleme sistemi | CMake |
| Sayısal analiz | Python ve NumPy |
| Görselleştirme | Matplotlib ve VTK çıktısı |
| Sürüm kontrolü | Git |
| Test altyapısı | CTest ve Python |

Mevcut CMake yapılandırması NVIDIA Ada Lovelace
GPU'larına karşılık gelen CUDA mimarisi 89'u hedefler.

Diğer GPU mimarilerine taşınabilirlik için yapılandırma
değişiklikleri ve ek doğrulama gereklidir.

## 3. Repository Organizasyonu

    GENESIS/
    |-- include/genesis/
    |-- src/
    |   |-- physics/
    |-- experiments/
    |-- tests/
    |-- scripts/
    |-- validation/
    |-- docs/
    |   |-- en/
    |   |-- tr/
    |-- output/
    |-- CMakeLists.txt
    |-- requirements.txt
    |-- README.md
    |-- README.tr.md
    |-- LICENSE
    |-- NOTICE

Header dosyaları yeniden kullanılabilir altyapıları,
yapılandırma yapılarını ve sayısal yardımcıları içerir.

Physics dizini CFD uygulamalarını içerir.

Experiments dizini ana çözücüye entegre edilmesi
zorunlu olmayan deneysel sayısal yöntemleri içerir.

Validation dizini tarihsel sayısal kanıtları saklar.

Üretilen simülasyon çıktıları Git dışında tutulur.

## 4. Hesaplama Bileşenleri

| Çalıştırılabilir dosya | Sorumluluk |
|---|---|
| genesis | İlk CUDA altyapısı |
| airfoil_demo | Parametrik kanat profili |
| genesis_optimize | Evrimsel optimizasyon |
| genesis_lbm | İlk lattice Boltzmann çözücüsü |
| genesis_lbm_validation | Ön CFD doğrulaması |
| genesis_lbm_forces | Silindir kuvvet ölçümleri |
| genesis_wind_tunnel | Orijinal rüzgar tüneli |
| genesis_cfd | Runtime yapılandırılabilir CFD |
| genesis_precision_lab | Sayısal hassasiyet deneyleri |

Tarihsel çözücü uygulamaları regresyon testleri
ve mühendislik izlenebilirliği için korunmaktadır.

Temel runtime CFD uygulaması genesis_cfd'dir.

## 5. Host Tarafı Yapılandırma

İlgili dosyalar:

- include/genesis/simulation_config.hpp
- include/genesis/cli.hpp
- include/genesis/device_config.hpp

SimulationConfig host tarafındaki simülasyon
parametrelerini temsil eder.

Komut satırı ayrıştırıcısı kullanıcı argümanlarını
doğrulanmış SimulationConfig nesnesine dönüştürür.

Doğrulama kapsamı:

- Minimum grid boyutları.
- Desteklenen popülasyon indeksleme aralığı.
- Veter boyutları.
- Pozitif Reynolds sayısı.
- Sonlu ve pozitif giriş hızı.
- Belirlenen giriş Mach sayısı sınırı.
- Desteklenen hücum açısı aralığı.
- Pozitif lattice viskozitesi.
- Geçerli iterasyon ve çıktı aralıkları.
- Checkpoint yapılandırma tutarlılığı.

DeviceConfig CUDA çekirdeklerinin ihtiyaç duyduğu
sayısal parametreleri içerir.

Trivially copyable ve standard-layout özelliklerine
sahiptir ve çekirdeklere değer olarak aktarılır.

## 6. GPU Bellek Sahipliği

İlgili dosya:

- include/genesis/device_buffer.hpp

DeviceBuffer, CUDA bellek tahsislerinin RAII tabanlı
sahipliğini sağlar.

Sorumlulukları:

- GPU bellek tahsisi.
- Otomatik kaynak serbest bırakma.
- Move-only sahiplik.
- Boyut kontrollü upload ve download işlemleri.
- CUDA hatalarının üst katmana aktarılması.

Bu soyutlama manuel bellek tahsis ve serbest bırakma
hatalarını azaltır.

CUDA çekirdeklerindeki bütün sınır dışı bellek
erişimlerini bağımsız olarak engellemez.

## 7. Popülasyon Bellek Düzeni

CFD çözücüsü D2Q9 popülasyonlarını
structure-of-arrays düzeninde saklar.

N lattice hücresi için popülasyon indeksi:

    index = direction * N + cell

Her popülasyon yönü GPU belleğinde bitişik
bir alan kaplar.

Ana çözücü FP32 popülasyon depolaması kullanır.

İki popülasyon tamponu tahsis edilir:

- Mevcut state.
- Sonraki state.

Her iterasyon sonunda tamponlar değiştirilir.

Bu yöntem streaming sırasında komşu hücrelerin
ihtiyaç duyduğu popülasyonların üzerine yazılmasını önler.

## 8. Yaklaşık GPU Bellek Gereksinimleri

İki popülasyon tamponunun bellek gereksinimi:

    2 * 9 * 4 * N = 72 * N byte

Diğer temel tahsisler:

- Katı hücre maskesi: yaklaşık N byte.
- Makroskobik alan: yaklaşık 12 * N byte.
- Collision residual alanı: yaklaşık 8 * N byte.
- Kuvvet ve kütle reduction tamponları.

Temel hücre başına tahsis tahmini:

    93 * N byte

Bu hesap reduction tamponlarını, CUDA runtime
maliyetlerini, allocator maliyetlerini ve diğer
yardımcı tahsisleri içermez.

| Grid | Temel bellek tahsisi tahmini |
|---|---:|
| 1024 x 512 | 46.5 MiB |
| 2048 x 1024 | 186 MiB |
| 4096 x 2048 | 744 MiB |

Bunlar analitik bellek tahsis tahminleridir.
Ölçülmüş maksimum GPU bellek tüketimi değildir.

## 9. Geometri Üretimi

İlgili dosya:

- include/genesis/airfoil.hpp

AirfoilGenome parametrik geometriyi şu
değişkenlerle tanımlar:

- Maksimum kamburluk.
- Kamburluk konumu.
- Kalınlık.
- Hücum açısı.

Geometri uygulaması NACA tipi üst ve alt yüzey
koordinatlarını hesaplar.

Runtime CFD çözücüsü bir poligon oluşturur ve
bunu katı hücre maskesine dönüştürür.

Maske host tarafında üretilerek GPU belleğine aktarılır.

Eğrisel yüzeyler ayrık katı hücrelerle temsil edilir.

Hücre altı sınır interpolasyonu henüz uygulanmamıştır.

## 10. CFD Yürütme Akışı

Temel simülasyon akışı:

    Komut satırı argümanlarını ayrıştır
                |
    Simülasyon yapılandırmasını doğrula
                |
    Device yapılandırmasını oluştur
                |
    GPU tamponlarını tahsis et
                |
    Katı geometriyi üret ve GPU'ya aktar
                |
    Popülasyonları başlat veya geri yükle
                |
    Simülasyon döngüsüne gir
                |
    Diagnostik ve checkpoint çıktılarını üret
                |
    Senkronize et ve çalışma süresini raporla

Her iterasyondaki yaklaşık işlem sırası:

    Mevcut collision sonrası popülasyonlar
                |
    İsteğe bağlı aerodinamik kuvvet ölçümü
                |
    İsteğe bağlı başlangıç kütle ölçümü
                |
    Pull streaming ve BGK collision
                |
    İsteğe bağlı ara kütle ölçümü
                |
    Giriş ve çıkış sınır koşulları
                |
    İsteğe bağlı son kütle ölçümü
                |
    Popülasyon tamponlarını değiştir
                |
    Prob ve alan diagnostikleri
                |
    İsteğe bağlı checkpoint
                |
    Periyodik sıcaklık kontrolü

Kuvvet ölçümleri bir sonraki streaming işleminden
önceki giden popülasyonları kullanır.

Prob ölçümleri tampon değişiminden sonraki
güncellenmiş state bilgisini kullanır.

Dolayısıyla mevcut iterasyon etiketleri bütün
diagnostikler için aynı örnekleme fazını temsil etmez.

## 11. CUDA Yürütme Modeli

Çözücü tek boyutlu CUDA thread eşlemesi kullanır.

Bir thread kendi lattice hücresini şu şekilde belirler:

    cell = blockIdx.x * blockDim.x + threadIdx.x

Temel collision çekirdeği her aktif thread için
bir lattice hücresi işler.

Thread gelen popülasyonları toplar, makroskobik
momentleri hesaplar, denge dağılımını değerlendirir
ve collision sonrası state bilgisini yazar.

Mevcut uygulama genel olarak 256 thread içeren
CUDA blokları kullanır.

Bu bir uygulama tercihidir.
Her GPU için optimum blok boyutu olduğu kanıtlanmamıştır.

## 12. Sınır Koşulu Mimarisi

Katı sınırlar GPU belleğindeki unsigned-byte
hücre maskesiyle temsil edilir.

Streaming çekirdeği kaynak hücre katı olduğunda
sabit halfway bounce-back uygular.

Ayrı bir sınır koşulu çekirdeği:

- Giriş denge popülasyonlarını.
- Çıkış popülasyon kopyalama işlemini.

uygular.

Enine yön periyodik indeksleme kullanır.

Mevcut giriş ve çıkış modelleri ön uygulamalardır
ve ek fiziksel doğrulama gerektirir.

## 13. Deterministik Kuvvet Diagnostikleri

Aerodinamik kuvvet hesabı iki CUDA çekirdeği kullanır.

Birinci aşama:

- Akışkan-katı momentum transferini hesapla.
- Thread seviyesinde FP64 kuvvet katkılarını biriktir.
- Sabit shared-memory blok reduction uygula.
- Her blok için kısmi kuvvet vektörünü sakla.

İkinci aşama:

- Blok seviyesindeki kısmi kuvvetleri oku.
- Sabit son FP64 reduction işlemini gerçekleştir.
- Toplam kuvvet vektörünü elde et.

Uygulama sırası belirsiz atomik kuvvet toplamalarından
kaçınır.

Geliştirme sistemindeki kontrollü restart deneyinde
bit düzeyinde tekrarlanabilirlik gösterilmiştir.

Platformlar arası bit düzeyinde tekrarlanabilirlik
garanti edilmemektedir.

## 14. Kütle Diagnostik Mimarisi

İlgili dosya:

- include/genesis/mass_diagnostics.cuh

Diagnostik sistem toplam akışkan kütlesini
deterministik FP64 reduction ile hesaplar.

Katı hücreler toplam akışkan kütlesine dahil edilmez.

Seçilen iterasyonlarda kütle, streaming ve collision
öncesinde, sonrasında ve sınır koşulları uygulandıktan
sonra ölçülür.

Collision çekirdeği ayrıca hücre başına collision
residual değerini kaydedebilir.

Residual dizisi global collision kütle residual
değerine indirgenir.

Streaming katkısı çıkarma yoluyla tahmin edilir.

Mevcut diagnostik sistem belirli iterasyonları
örnekler ve eksiksiz kümülatif sınır akısı bütçesi
oluşturmaz.

## 15. Checkpoint Mimarisi

İlgili dosya:

- include/genesis/checkpoint.hpp

İkili checkpoint formatı:

| Alan | Temsil |
|---|---|
| Dosya imzası | 8 byte |
| Sürüm | uint32 |
| Tamamlanan iterasyon | uint32 |
| Grid boyutları | İki uint32 |
| Fiziksel parametreler | Dört FP32 |
| Popülasyon sayısı | uint64 |
| Popülasyon state bilgisi | FP32 dizisi |
| Bütünlük checksum | uint64 |

Sabit dosya maliyeti 56 byte'tır.

Popülasyon verisi lattice hücresi başına
36 byte gerektirir.

Toplam checkpoint boyutu:

    56 + 36 * N byte

Format aktif collision sonrası state bilgisini saklar.

Checkpoint yükleme işlemi metadata, beklenen boyut,
popülasyon sayısı, iterasyon ve checksum doğrulaması yapar.

Mevcut format native byte order kullanır.

FNV-1a checksum kazara oluşan bozulmaları tespit
etmeye yardımcı olur ancak kriptografik doğrulama değildir.

Checkpoint değiştirme işlemi geçici dosya ve
rename kullanır.

Elektrik kesintisine karşı tam dayanıklılık ve
eşzamanlı yazıcı desteği bulunmamaktadır.

## 16. Termal Koruma

İlgili dosya:

- include/genesis/thermal_guard.hpp

GPU sıcaklığı nvidia-smi üzerinden sorgulanır.

Uygulanan sıcaklık eşikleri:

| Sıcaklık | İşlem |
|---|---|
| 80 C altında | Normal çalışma |
| 80 C ve üzeri | Sıcaklık uyarısı |
| 83 C ve üzeri | Soğutma beklemesi |
| 85 C ve üzeri | Exception ile durdurma |
| 75 C ve altı | Soğutma sonrası devam |

Sıcaklık sürekli değil, periyodik olarak örneklenir.

Mekanizma harici sıcaklık sorgusunun başarılı
olmasına bağlıdır.

Termal durdurma sırasında acil checkpoint
oluşturulması garanti edilmemektedir.

Donanım koruması GPU ve sistem firmware'inin
sorumluluğunda kalmaktadır.

## 17. Evrimsel Optimizasyon Mimarisi

Optimizasyon prototipi aşağıdaki işlemleri birleştirir:

- Host tarafında popülasyon üretimi.
- GPU üzerinde analitik fitness değerlendirmesi.
- Host tarafında sıralama ve elit seçimi.
- Çaprazlama.
- Mutasyon.
- Parametre sınırlarının uygulanması.

Optimizasyon motoru her aday için CFD çözmek yerine
analitik aerodinamik surrogate model kullanır.

Varsayılan prototip parametreleri:

- Popülasyon: 4096.
- Nesil: 200.
- Elit sayısı: 128.
- Rastgele sayı tohumu: 42.

Optimizasyon motoru ve CFD çözücüsü henüz birleşik
bir değerlendirme arayüzüyle bağlanmamıştır.

## 18. Deneysel Precision Mimarisi

İlgili dosya:

- experiments/lbm_precision.cu

Precision laboratuvarı derleme zamanı template
seçimiyle çalışan altı collision varyantı içerir.

Laboratuvar sayısal korunum davranışını izole
etmek için periyodik sınırlar kullanır.

Deneysel conservative FP32 operatörü ana CFD
uygulamasından ayrı tutulmaktadır.

Bu ayrım, ön deney sonuçlarının mevcut runtime
çözücü referansını sessizce değiştirmesini önler.

## 19. Test Mimarisi

Proje otomatik test yürütmesi için CTest kullanır.

Test paketi yapılandırma doğrulaması, komut satırı
ayrıştırma, GPU bellek altyapısı, checkpoint bütünlüğü
ve CUDA restart regresyonunu kapsar.

Restart entegrasyon testi ayrı simülasyon süreçleri
çalıştırarak çıktılarını karşılaştırır.

Kaydedilen referansta sekiz test başarılıdır.

Yazılım testlerinin başarılı olması eksiksiz fiziksel
doğrulama veya sayısal yakınsama anlamına gelmez.

## 20. Çıktı ve Görselleştirme

CFD çözücüsü diagnostik CSV dosyaları ve VTK
alan çıktıları üretir.

Python scriptleri sayısal analiz gerçekleştirir
ve görselleştirmeler oluşturur.

Diagnostik çıktılar aerodinamik kuvvetleri,
prob ölçümlerini ve kütle korunumu bilgilerini içerir.

Üretilen çıktılar Git dışında tutulur.

Seçilen doğrulama kayıtları mühendislik kanıtlarını
korumak amacıyla ayrı olarak saklanır.

## 21. Mimari Sınırlamalar

Mevcut mimari aşağıdaki yetenekleri uygulamamaktadır:

- Multi-GPU domain decomposition.
- Dağıtık MPI yürütmesi.
- Üç boyutlu lattice modelleri.
- Adaptif grid inceltme.
- Asenkron checkpoint pipeline.
- Eksiksiz platformlar arası GPU soyutlaması.
- Entegre CFD tabanlı evrimsel optimizasyon.
- Üretim seviyesinde hata toleransı.

Bu sınırlamalar tamamlanmış yetenekler olarak
gösterilmek yerine açıkça belgelenmektedir.

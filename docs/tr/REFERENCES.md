# GENESIS Bilimsel ve Teknik Kaynakları

## 1. Amaç

Bu belge GENESIS ile ilişkili bilimsel literatürü,
sayısal yöntemleri ve teknik dokümantasyonu listeler.

Kaynaklar uygulanan ve deneysel yöntemlerin teorik
temellerini ve bilimsel arka planını oluşturur.

Kaynakların listelenmesi kurumsal bağlantı, destek,
bağımsız doğrulama veya sertifikasyon anlamına gelmez.

Bazı kaynaklar mevcut uygulamalardan ziyade gelecekte
geliştirilmesi planlanan yöntemleri açıklamaktadır.

## 2. Kinetik Teori ve BGK Collision

Bhatnagar, P. L., Gross, E. P., and Krook, M. (1954).

A Model for Collision Processes in Gases. I. Small
Amplitude Processes in Charged and Neutral One-Component
Systems.

Physical Review, 94, 511-525.

https://doi.org/10.1103/PhysRev.94.511

İlgili konular:

- Denge durumuna doğru gevşeme.
- BGK collision yaklaşımı.
- Akışkan davranışının kinetik temsili.

## 3. Lattice Boltzmann Yöntemi

Qian, Y. H., d'Humieres, D., and Lallemand, P. (1992).

Lattice BGK Models for Navier-Stokes Equation.

Europhysics Letters, 17(6), 479-484.

https://doi.org/10.1209/0295-5075/17/6/001

İlgili konular:

- Ayrık lattice hız modelleri.
- Lattice BGK formülasyonu.
- Makroskobik akışkan denklemlerinin elde edilmesi.

## 4. Genel Lattice Boltzmann Teorisi

Kruger, T., Kusumaatmaja, H., Kuzmin, A., Shardt, O.,
Silva, G., and Viggen, E. M. (2017).

The Lattice Boltzmann Method: Principles and Practice.

Springer.

https://doi.org/10.1007/978-3-319-44649-3

İlgili konular:

- D2Q9 lattice formülasyonu.
- Denge dağılım fonksiyonları.
- Makroskobik momentler.
- Collision ve streaming.
- Sınır koşulları.
- Lattice birim dönüşümleri.
- Sayısal kararlılık.

## 5. Hesaplamalı Akışkanlar Dinamiği

Anderson, J. D. (1995).

Computational Fluid Dynamics: The Basics with Applications.

McGraw-Hill.

İlgili konular:

- Korunum denklemleri.
- CFD temelleri.
- Sayısal ayrıklaştırma.
- Sınır koşulları.
- Sayısal akış çözümlerinin yorumlanması.

## 6. Momentum Exchange ve Katı Sınırlar

Ladd, A. J. C. (1994).

Numerical simulations of particulate suspensions via
a discretized Boltzmann equation. Part 1.
Theoretical foundation.

Journal of Fluid Mechanics, 271, 285-309.

https://doi.org/10.1017/S0022112094001771

İlgili konular:

- Akışkan-katı momentum transferi.
- Lattice Boltzmann katı sınırları.
- Hidrodinamik kuvvet hesabı.

## 7. Eğrisel Sınır Uygulamaları

Bouzidi, M., Firdaouss, M., and Lallemand, P. (2001).

Momentum transfer of a Boltzmann-lattice fluid with
boundaries.

Physics of Fluids, 13, 3452-3459.

https://doi.org/10.1063/1.1399290

İlgili konular:

- Interpolated bounce-back.
- Eğrisel katı sınırlar.
- İyileştirilmiş geometrik sınır temsili.

Uygulama durumu:

Interpolasyonlu eğrisel sınır uygulaması gelecekteki
geliştirme hedeflerinden biridir. Mevcut runtime
çözücüsü rasterize edilmiş katı geometriyle sabit
halfway bounce-back kullanmaktadır.

## 8. Lattice Boltzmann Sınır Koşulları

Zou, Q., and He, X. (1997).

On pressure and velocity boundary conditions for
the lattice Boltzmann BGK model.

Physics of Fluids, 9, 1591-1598.

https://doi.org/10.1063/1.869307

İlgili konular:

- Hız sınır koşulları.
- Basınç sınır koşulları.
- Açık sınırlarda popülasyonların yeniden oluşturulması.

Uygulama durumu:

Bu kaynak gelecekteki sınır koşulu iyileştirmeleri
için teorik arka plan sağlar. Mevcut giriş ve çıkış
uygulamaları daha basit yöntemler kullanmaktadır.

## 9. Kayan Nokta Aritmetiği

Goldberg, D. (1991).

What Every Computer Scientist Should Know About
Floating-Point Arithmetic.

ACM Computing Surveys, 23(1), 5-48.

https://doi.org/10.1145/103162.103163

İlgili konular:

- Kayan nokta temsili.
- Yuvarlama hataları.
- Sayısal iptal.
- Birikimli hesaplama hataları.
- Sayısal tekrarlanabilirlik.

## 10. IEEE Kayan Nokta Standardı

IEEE Std 754-2019.

IEEE Standard for Floating-Point Arithmetic.

https://doi.org/10.1109/IEEESTD.2019.8766229

İlgili konular:

- Binary32 ve binary64 temsilleri.
- Kayan nokta yuvarlaması.
- Aritmetik davranış.
- Hassasiyet sınırlamaları.

GENESIS resmi IEEE uygunluk sertifikasyonu
iddiasında bulunmamaktadır.

## 11. Sayısal Kararlılık ve Doğruluk

Higham, N. J. (2002).

Accuracy and Stability of Numerical Algorithms.

Second edition.

Society for Industrial and Applied Mathematics.

https://doi.org/10.1137/1.9780898718027

İlgili konular:

- Sayısal hata analizi.
- Kayan nokta birikim hataları.
- Sayısal kararlılık.
- Hesaplanan sonuçların yorumlanması.

## 12. Düşük Hassasiyetli Lattice Boltzmann Hesaplaması

Lehmann, M., Krause, M. J., Amati, G., Sega, M.,
Harting, J., and Gekle, S. (2022).

Accuracy and performance of the lattice Boltzmann
method with 64-bit, 32-bit, and customized 16-bit
number formats.

Physical Review E, 106, 015308.

https://doi.org/10.1103/PhysRevE.106.015308

İlgili konular:

- LBM kayan nokta hassasiyeti.
- Kaydırılmış popülasyon temsilleri.
- Sayısal doğruluk.
- Bellek ve hesaplama performansı.

Bu literatür GENESIS kapsamında gerçekleştirilen
precision deneyleriyle doğrudan ilişkilidir.

Deneysel conservative FP32 düzeltmesi matematiksel
temeller ve mühendislik günlüğünde ayrıca belgelenmiştir.

Kapsamlı literatür incelemesi yapılmadan bilimsel
özgünlük veya öncelik iddiasında bulunulmamaktadır.

## 13. Grid Yakınsaması ve Sayısal Belirsizlik

Roache, P. J. (1994).

Perspective: A Method for Uniform Reporting of
Grid Refinement Studies.

Journal of Fluids Engineering, 116(3), 405-413.

https://doi.org/10.1115/1.2910291

İlgili konular:

- Grid inceltme.
- Richardson ekstrapolasyonu.
- Grid Convergence Index.
- Sayısal belirsizlik raporlaması.

GENESIS kanat profili deneyinde asimptotik grid
yakınsamasını henüz kanıtlayamamıştır.

## 14. Ayrıklaştırma Belirsizliği

Celik, I. B., Ghia, U., Roache, P. J.,
Freitas, C. J., Coleman, H., and Raad, P. E. (2008).

Procedure for Estimation and Reporting of Uncertainty
Due to Discretization in CFD Applications.

Journal of Fluids Engineering, 130(7), 078001.

https://doi.org/10.1115/1.2960953

İlgili konular:

- Gözlemlenen yakınsama mertebesi.
- Ayrıklaştırma belirsizliği.
- Grid inceltme metodolojisi.
- CFD sayısal kanıtlarının raporlanması.

## 15. Doğrulama ve Geçerleme

Oberkampf, W. L., and Roy, C. J. (2010).

Verification and Validation in Scientific Computing.

Cambridge University Press.

İlgili konular:

- Kod doğrulaması.
- Çözüm doğrulaması.
- Fiziksel geçerleme.
- Sayısal belirsizlik.
- Sayısal ve modelleme hatalarının ayrılması.

## 16. NACA Kanat Profili Geometrisi

Jacobs, E. N., Ward, K. E., and Pinkerton, R. M. (1933).

The Characteristics of 78 Related Airfoil Sections
from Tests in the Variable-Density Wind Tunnel.

NACA Report No. 460.

NASA Technical Reports Server:

https://ntrs.nasa.gov/

İlgili konular:

- NACA kanat profili aileleri.
- Parametrik kanat profili geometrisi.
- Kalınlık ve kamburluk dağılımları.

GENESIS kapalı firar kenarı elde etmek için
değiştirilmiş kalınlık katsayısı içeren NACA tipi
geometri formülasyonu kullanmaktadır.

## 17. Aerodinamik Teori

Anderson, J. D.

Fundamentals of Aerodynamics.

McGraw-Hill.

İlgili konular:

- İnce kanat profili teorisi.
- Kaldırma ve sürükleme katsayıları.
- Reynolds sayısı.
- Sonlu kanat etkileri.
- İndüklenmiş sürükleme.
- Aerodinamik kuvvet normalizasyonu.

GENESIS analitik optimizasyon surrogate modeli
basitleştirilmiş aerodinamik yaklaşımlar kullanır.

Doğrulanmış CFD veya deneysel aerodinamik
ölçümlerin yerine geçmez.

## 18. Evrimsel Optimizasyon

Holland, J. H. (1975).

Adaptation in Natural and Artificial Systems.

University of Michigan Press.

İlgili konular:

- Popülasyon tabanlı optimizasyon.
- Seçilim.
- Çaprazlama.
- Mutasyon.
- Evrimsel arama.

GENESIS analitik aerodinamik fitness fonksiyonu
kullanan basitleştirilmiş bir evrimsel optimizasyon
prototipi uygulamaktadır.

## 19. CUDA Programlama

NVIDIA CUDA C++ Programming Guide.

https://docs.nvidia.com/cuda/cuda-c-programming-guide/

NVIDIA CUDA C++ Best Practices Guide.

https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/

İlgili konular:

- CUDA yürütme modeli.
- Device bellek yönetimi.
- Global ve shared memory.
- Thread senkronizasyonu.
- Memory coalescing.
- GPU sayısal hesaplaması.
- Performans optimizasyonu.

## 20. GPU Kayan Nokta Hesaplaması

NVIDIA.

Floating Point and IEEE 754 Compliance for NVIDIA GPUs.

https://docs.nvidia.com/cuda/floating-point/

İlgili konular:

- GPU kayan nokta aritmetiği.
- Fused multiply-add.
- Aritmetik hassasiyet.
- İşlem sıralaması.
- CPU ve GPU sayısal farklılıkları.

## 21. GPU Performans Analizi

NVIDIA Nsight Compute Documentation.

https://docs.nvidia.com/nsight-compute/

NVIDIA Nsight Systems Documentation.

https://docs.nvidia.com/nsight-systems/

İlgili konular:

- Kernel profillemesi.
- Bellek performansı.
- Register kullanımı.
- Occupancy.
- Yürütme zaman çizelgeleri.
- Performans darboğazı analizi.

Sistematik profiler tabanlı karakterizasyon
gelecekteki geliştirme hedeflerinden biridir.

## 22. Yazılım Mühendisliği Dokümantasyonu

CMake Documentation:

https://cmake.org/documentation/

NumPy Documentation:

https://numpy.org/doc/

Matplotlib Documentation:

https://matplotlib.org/stable/

VTK Documentation:

https://docs.vtk.org/

Git Documentation:

https://git-scm.com/doc

Bu kaynaklar derleme sistemi, sayısal analiz,
görselleştirme ve sürüm kontrolü süreçleriyle ilgilidir.

## 23. Dahili Mühendislik Kanıtları

Projeye özgü sayısal kanıtlar şu belgelerde açıklanır:

- PHYSICS.md
- MATHEMATICS.md
- ARCHITECTURE.md
- ENGINEERING_LOG.md
- VALIDATION.md
- BENCHMARKS.md

Tarihsel deney kayıtları repository içerisindeki
validation dizininde korunmaktadır.

Harici bilimsel literatür ve dahili deneysel
kanıtlar farklı amaçlara hizmet eder.

Harici literatür teorik bağlamı oluşturur.
Dahili deneyler bu özel yazılım uygulamasının
gözlemlenen davranışını belgeler.

## 24. Bilimsel Dürüstlük

GENESIS bağımsız araştırma yazılımıdır.

Proje sayısal yöntemlerinin evrensel olarak doğru,
bilimsel açıdan özgün, üretime hazır veya bağımsız
olarak sertifikalandırılmış olduğunu iddia etmez.

Yayımlanmış bilimsel literatür belirli bir yazılım
uygulamasının doğruluğunu tek başına kanıtlamaz.

Uygulamaya özgü bütün iddialar destekleyici
sayısal kanıt gerektirir.

Başarısız deneyler, çözülememiş sayısal hatalar
ve eksik doğrulamalar mühendislik kaydının
bir parçası olarak korunmaktadır.

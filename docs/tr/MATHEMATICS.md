# GENESIS'in Matematiksel Temelleri

## 1. Lattice Birimleri

Çözücü boyutsuz lattice birimleri kullanır:

$$
\Delta x=\Delta t=1
$$

Hız, yoğunluk, viskozite ve kuvvet büyüklükleri
bu birim sistemi içerisinde tutarlı yorumlanmalıdır.

## 2. Boltzmann Denklemi

Dış kuvvet bulunmayan sürekli kinetik denklem:

$$
\frac{\partial f}{\partial t}
+\boldsymbol{\xi}\cdot\nabla f
=\Omega(f)
$$

Burada f parçacık dağılım fonksiyonunu,
xi mikroskobik hızı ve Omega collision operatörünü
ifade eder.

## 3. BGK Yaklaşımı

Bhatnagar-Gross-Krook yaklaşımı collision integralini
denge dağılımına doğru gevşeme ile değiştirir:

$$
\Omega(f)=-\frac{f-f^{eq}}{\tau}
$$

Ayrık lattice gevşeme frekansı:

$$
\omega=\frac{1}{\tau}
$$

## 4. D2Q9 Hız Kümesi

D2Q9, iki uzamsal boyut ve dokuz ayrık hız yönünden oluşur.

| İndeks | cx | cy | Ağırlık | Karşıt yön |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 4/9 | 0 |
| 1 | 1 | 0 | 1/9 | 3 |
| 2 | 0 | 1 | 1/9 | 4 |
| 3 | -1 | 0 | 1/9 | 1 |
| 4 | 0 | -1 | 1/9 | 2 |
| 5 | 1 | 1 | 1/36 | 7 |
| 6 | -1 | 1 | 1/36 | 8 |
| 7 | -1 | -1 | 1/36 | 5 |
| 8 | 1 | -1 | 1/36 | 6 |

Lattice ağırlıkları kesin aritmetikte aşağıdaki
özdeşlikleri sağlar:

$$
\sum_i w_i=1
$$

$$
\sum_i w_i c_{i\alpha}=0
$$

$$
\sum_i w_i c_{i\alpha}c_{i\beta}
=c_s^2\delta_{\alpha\beta}
$$

Lattice ses hızının karesi:

$$
c_s^2=\frac{1}{3}
$$

## 5. Makroskobik Momentler

Yoğunluk sıfırıncı momenttir:

$$
\rho=\sum_i f_i
$$

Momentum birinci momenttir:

$$
\rho\mathbf{u}=\sum_i f_i\mathbf{c}_i
$$

Hız:

$$
\mathbf{u}=\frac{\sum_i f_i\mathbf{c}_i}{\rho}
$$

İkinci ham moment:

$$
\Pi_{\alpha\beta}
=\sum_i f_i c_{i\alpha}c_{i\beta}
$$

Bu moment momentum taşınımı ve gerilmelerle ilişkilidir.

## 6. Denge Dağılımı

GENESIS standart ikinci dereceden izotermal
D2Q9 denge dağılımını kullanır:

$$
f_i^{eq}=w_i\rho
\left[
1+3(\mathbf{c}_i\cdot\mathbf{u})
+\frac{9}{2}(\mathbf{c}_i\cdot\mathbf{u})^2
-\frac{3}{2}|\mathbf{u}|^2
\right]
$$

Kesin aritmetikte denge dağılımının sıfırıncı ve
birinci momentleri korunan büyüklüklerle eşleşir:

$$
\sum_i f_i^{eq}=\rho
$$

$$
\sum_i\mathbf{c}_i f_i^{eq}=\rho\mathbf{u}
$$

Bu polinom düşük Mach sayısı yaklaşımıdır.
Sürekli Maxwell-Boltzmann dağılımının tamamı değildir.

## 7. Ayrık Collision ve Streaming

Lattice Boltzmann evrim denklemi:

$$
f_i(\mathbf{x}+\mathbf{c}_i,t+1)
=f_i(\mathbf{x},t)
-\omega[f_i(\mathbf{x},t)-f_i^{eq}(\mathbf{x},t)]
$$

CUDA uygulaması pull streaming ardından yerel collision
gerçekleştirir ve collision sonrası popülasyonları saklar.

Her iterasyon sonunda iki popülasyon tamponu değiştirilir.

Sabit katı kaynak hücrelerinde halfway bounce-back,
gelen popülasyonu hedef akışkan hücresindeki karşıt
collision sonrası popülasyonla değiştirir.

## 8. Relaxation Time ve Viskozite

Standart D2Q9 BGK hidrodinamik limiti:

$$
\nu=c_s^2(\tau-\frac{1}{2})
$$

Dolayısıyla:

$$
\tau=\frac{1}{2}+3\nu
$$

Reynolds sayısı kullanıldığında:

$$
\tau=\frac{1}{2}+\frac{3Uc}{Re}
$$

Pozitif lattice viskozitesi için:

$$
\tau>\frac{1}{2}
$$

Bu koşul gereklidir ancak sayısal kararlılığı
tek başına garanti etmez.

Viskozite ilişkisi standart Chapman-Enskog
analizinden elde edilir.

Chapman-Enskog açılımının eksiksiz türetimi
bu belgenin kapsamı dışındadır.

## 9. Collision Korunumu

Dış kuvvet bulunmayan collision işlemi kesin
aritmetikte aşağıdaki koşulları sağlamalıdır:

$$
\sum_i(f_i^*-f_i)=0
$$

$$
\sum_i\mathbf{c}_i(f_i^*-f_i)=0
$$

Yıldız işareti collision sonrası popülasyonu ifade eder.

Bu özdeşlikler denge dağılımının yoğunluk ve momentum
momentlerinin gelen popülasyonlarla eşleşmesinden doğar.

Kayan nokta temsil ve yuvarlama hataları bu
özdeşliklerin sayısal olarak bozulmasına neden olabilir.

## 10. FP32 Ağırlık Temsil Hatası

Geleneksel FP32 lattice ağırlıkları FP64 ile
toplandığında:

$$
\sum_i w_i^{FP32}=1.00000000745058060
$$

Temsil hatası:

$$
\epsilon_w=7.4505805969\times10^{-9}
$$

Durgun denge durumunun basitleştirilmiş modeli için
yalnızca ağırlıklardan kaynaklanan tahmini kütle sapması:

$$
\Delta M\approx\omega\epsilon_w M
$$

Bu ifade açıklayıcı bir yaklaşımdır.
Eksiksiz bir kayan nokta hata modeli değildir.

FP64 ağırlık deneyi, örneklenen ortalama collision
kütle sapmasının mutlak değerini yüzde 93.329904 azaltmıştır.

Ancak deney tür yükseltmesi, başlangıç koşulları
ve giriş denge hesaplarını da değiştirmiştir.

Ağırlık temsil hatasının bağımsız katkısı
tam olarak izole edilmemiştir.

## 11. Zero-Centered Popülasyon Temsili

Referans yoğunluğu bir olarak seçilir ve kaydırılmış
popülasyonlar tanımlanır:

$$
g_i=f_i-w_i
$$

Yoğunluk:

$$
\rho=1+\sum_i g_i
$$

Momentum:

$$
\rho\mathbf{u}=\sum_i g_i\mathbf{c}_i
$$

Bu özdeşlikler kesin lattice ağırlık momentlerini varsayar.

Yoğunluk pertürbasyonu:

$$
\delta\rho=\rho-1
$$

Kaydırılmış denge dağılımı doğrudan hesaplanabilir:

$$
g_i^{eq}=w_i\left[
\delta\rho+\rho
\left(
3\mathbf{c}_i\cdot\mathbf{u}
+\frac{9}{2}(\mathbf{c}_i\cdot\mathbf{u})^2
-\frac{3}{2}|\mathbf{u}|^2
\right)
\right]
$$

Kaydırılmış BGK collision işlemi:

$$
g_i^*=g_i-\omega(g_i-g_i^{eq})
$$

Bu temsil referans dengeye yakın durumlarda
saklanan popülasyonların büyüklüğünü azaltır.

Küçük yoğunluk ve hız pertürbasyonlarının kayan
nokta çözünürlüğünü iyileştirebilir.

Ancak tek başına momentum korunumunu garanti etmez.

## 12. Conservative FP32 Collision Düzeltmesi

Deneysel operatör experiments/lbm_precision.cu
dosyasında MODE 5 olarak uygulanmıştır.

Önce geçici collision sonrası popülasyonlar
FP32 aritmetiğiyle hesaplanır.

Yerel korunum residual değerleri:

$$
r_M=\sum_i(g_i-g_i^*)
$$

$$
r_x=\sum_i c_{ix}(g_i-g_i^*)
$$

$$
r_y=\sum_i c_{iy}(g_i-g_i^*)
$$

D2Q9 indeks sırasındaki düzeltme vektörü:

$$
\delta\mathbf{g}=
(r_M,r_x/2,r_y/2,-r_x/2,-r_y/2,0,0,0,0)
$$

Düzeltilmiş popülasyonlar:

$$
\widehat{g}_i=g_i^*+\delta g_i
$$

### Kütle düzeltmesi

$$
\sum_i\delta g_i=r_M
$$

Dolayısıyla kesin aritmetikte:

$$
\sum_i\widehat{g}_i=\sum_i g_i
$$

### X momentum düzeltmesi

$$
\sum_i c_{ix}\delta g_i
=\frac{r_x}{2}+\frac{r_x}{2}=r_x
$$

### Y momentum düzeltmesi

$$
\sum_i c_{iy}\delta g_i
=\frac{r_y}{2}+\frac{r_y}{2}=r_y
$$

Düzeltme kesin aritmetikte gelen popülasyonların
sıfırıncı ve birinci momentlerini geri kazandırır.

### İkinci ham momentin korunması

Düzeltme ayrıca şu koşulu sağlar:

$$
\sum_i c_{i\alpha}c_{i\beta}\delta g_i=0
$$

Merkez popülasyonun hızı sıfırdır.

Karşıt eksenel düzeltmeler köşegen ikinci momentlerde
birbirini götürür. Karma ikinci momentler sıfır kalır.

Böylece geçici collision sonrası dağılımın ikinci
ham momenti kesin aritmetikte korunur.

Bu sonuç bütün yüksek dereceli momentlerin veya
merkezî momentlerin korunduğunu göstermez.

### Kayan nokta sınırlamaları

Residual ve düzeltmeler FP32 ile hesaplanmaktadır.

Dolayısıyla kayan nokta aritmetiğinde tam korunum
garanti edilmemektedir.

Popülasyon pozitifliği, kararlılık, fiziksel doğruluk
ve katı sınırlar yakınındaki davranış ayrıca test edilmelidir.

Operatör deneysel aşamadadır ve henüz ana CFD
çözücüsüne entegre edilmemiştir.

Matematiksel özgünlük iddiasında bulunulmamaktadır.

## 13. Momentum Exchange Kuvvet Hesabı

Sabit halfway bounce-back bağlantısında katıya
aktarılan momentum:

$$
\Delta\mathbf{p}_i=2f_i^*\mathbf{c}_i
$$

Toplam lattice kuvveti:

$$
\mathbf{F}=\sum_{\mathrm{links}}
2f_i^*\mathbf{c}_i
$$

Ana çözücü kuvvet hesabının tekrarlanabilirliğini
iyileştirmek için iki aşamalı sabit FP64 reduction kullanır.

## 14. Deterministik Reduction

Kayan nokta toplaması genel durumda birleşme
özelliğini sağlamaz:

$$
(a+b)+c\ne a+(b+c)
$$

Sırası belirli olmayan atomik toplama, aynı giriş
popülasyonları için farklı yuvarlama sonuçları üretebilir.

GENESIS sabit blok içi reduction ağaçları ve sabit
son reduction aşaması kullanır.

Bit düzeyinde tekrarlanabilirlik kontrollü restart
deneyinde gösterilmiştir.

Bütün GPU mimarileri veya derleyici yapılandırmaları
için garanti edilmemektedir.

## 15. Grid Yakınsaması

r grid inceltme oranı olmak üzere gözlemlenen
yakınsama mertebesi:

$$
p=\frac{\ln|(\phi_3-\phi_2)/(\phi_2-\phi_1)|}{\ln r}
$$

1, 2 ve 3 indeksleri sırasıyla ince, orta ve kaba
grid seviyelerini ifade eder.

Richardson ekstrapolasyonu:

$$
\phi_{\mathrm{ext}}
=\phi_1+\frac{\phi_1-\phi_2}{r^p-1}
$$

Gösterge niteliğindeki ince grid yakınsama indeksi:

$$
GCI_{\mathrm{fine}}
=F_s\frac{|(\phi_1-\phi_2)/\phi_1|}{r^p-1}
$$

Temel deneyde güvenlik katsayısı 1.25 olarak alınmıştır.

Gözlemlenen yaklaşık 0.103624 mertebesi asimptotik
yakınsama rejimini doğrulamak için yetersizdir.

Relaxation time grid seviyeleri arasında değişmektedir.

Ekstrapolasyon ve GCI sonuçları doğrulanmış belirsizlik
tahminleri olarak kullanılmamalıdır.

## 16. Performans Metriği

Saniyede milyon lattice güncellemesi:

$$
MLUPS=\frac{N_xN_yN_{\mathrm{steps}}}{10^6t}
$$

Tarihsel ölçümler diagnostik ve deneye özgü
yürütme maliyetlerini içermektedir.

## 17. İlgili Kaynak Kodlar

- include/genesis/simulation_config.hpp
- include/genesis/mass_diagnostics.cuh
- src/physics/runtime_solver.cu
- experiments/lbm_precision.cu
- scripts/grid_convergence.py
- validation/precision_lab_v4.csv

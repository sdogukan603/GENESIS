# GENESIS'in Fiziksel Temelleri

## 1. Kapsam

GENESIS, D2Q9 Lattice Boltzmann yöntemi ve BGK collision
operatörü kullanarak iki boyutlu, izotermal ve zayıf
sıkıştırılabilir akışları modellemektedir.

Temel fiziksel ilkeler kütle ve doğrusal momentum
korunumudur.

Mevcut çözücü bağımsız bir enerji denklemi çözmez
ve ısı transferini modellemez.

## 2. Kütlenin Korunumu

Süreklilik denklemi:

$$
\frac{\partial \rho}{\partial t}
+\nabla\cdot(\rho\mathbf{u})=0
$$

Burada rho yoğunluğu, u akışkan hızını ve t zamanı
ifade eder.

Sabit bir kontrol hacmi için:

$$
\frac{d}{dt}\int_V\rho\,dV
=-\int_{\partial V}\rho\mathbf{u}\cdot\mathbf{n}\,dA
$$

Açık bir hesaplama alanındaki toplam kütle,
giriş ve çıkış akıları nedeniyle değişebilir.

Toplam kütlenin değişmesi tek başına fiziksel korunum
yasasının ihlal edildiğini göstermez.

Kütle kaynağı bulunmayan periyodik bir alanda toplam
kütle, sayısal hatalar dışında sabit kalmalıdır.

## 3. Momentumun Korunumu

Newton'un ikinci hareket yasasının akışkanlar
mekaniğine uygulanması momentum denklemini verir.

Newtonyen bir akışkan için:

$$
\rho\left(
\frac{\partial\mathbf{u}}{\partial t}
+\mathbf{u}\cdot\nabla\mathbf{u}
\right)
=-\nabla p+\nabla\cdot\boldsymbol{\tau}
+\rho\mathbf{b}
$$

Burada p basınç, tau viskoz gerilme tensörü ve
b birim kütle başına hacimsel kuvvettir.

Sabit dinamik viskoziteli, sıkıştırılamaz Newtonyen
akışkan için:

$$
\nabla\cdot\mathbf{u}=0
$$

$$
\rho\left(
\frac{\partial\mathbf{u}}{\partial t}
+\mathbf{u}\cdot\nabla\mathbf{u}
\right)
=-\nabla p+\mu\nabla^2\mathbf{u}
+\rho\mathbf{b}
$$

GENESIS bu denklemleri doğrudan ayrıklaştırmaz.

Lattice Boltzmann formülasyonu, uygun düşük Mach
ve süreklilik varsayımları altında karşılık gelen
hidrodinamik davranışı yaklaşık olarak üretir.

## 4. Enerjinin Korunumu

Termodinamiğin birinci yasası, uygun şekilde
tanımlanmış bir sistemde toplam enerjinin korunmasını
gerektirir.

Ancak mevcut izotermal D2Q9 BGK formülasyonu sıcaklığı
veya toplam enerjiyi bağımsız olarak hesaplamaz.

Bu nedenle aşağıdaki yetenekler henüz bulunmamaktadır:

- Termal akışkan simülasyonları.
- Aerodinamik ısınma.
- Birleşik ısı transferi.
- Şok dalgası termodinamiği.
- Sıcaklığa bağlı malzeme özellikleri.

GPU sıcaklık takibi bir donanım koruma mekanizmasıdır.
Fiziksel termal simülasyon değildir.

## 5. Newtonyen Akışkan Varsayımı

Basit kayma akışında Newton'un viskozite yasası:

$$
\tau_{xy}=\mu\frac{\partial u_x}{\partial y}
$$

Kinematik viskozite:

$$
\nu=\frac{\mu}{\rho}
$$

Mevcut çözücü Newtonyen akışkan davranışını varsayar.

Newtonyen olmayan akışkan modelleri uygulanmamıştır.

## 6. Reynolds Sayısı

Reynolds sayısı, atalet etkilerinin viskoz etkilere
oranını ifade eder:

$$
Re=\frac{UL}{\nu}
$$

Kanat profili simülasyonlarında karakteristik uzunluk
olarak veter uzunluğu kullanılır.

GENESIS lattice viskozitesini şu şekilde hesaplar:

$$
\nu=\frac{Uc}{Re}
$$

Reynolds benzerliği gereklidir ancak tek başına
tam aerodinamik benzerlik için yeterli değildir.

## 7. Mach Sayısı

Mach sayısı:

$$
Ma=\frac{U}{c_s}
$$

D2Q9 lattice sisteminde ses hızı:

$$
c_s=\frac{1}{\sqrt{3}}
$$

Dolayısıyla:

$$
Ma=\sqrt{3}U
$$

Runtime yapılandırması 0,2 üzerindeki giriş Mach
sayılarını reddeder.

Bu kontrol, hesaplama alanındaki bütün yerel Mach
sayılarının aynı sınırın altında kalmasını garanti etmez.

## 8. Basınç ve Yoğunluk

İzotermal lattice durum denklemi:

$$
p=c_s^2\rho
$$

Referans yoğunluğu 1 olan gösterge basıncı:

$$
p_g=\frac{\rho-1}{3}
$$

Bu büyüklükler lattice birimlerindedir.

SI birimlerine dönüşüm için uygun fiziksel
ölçeklendirme gereklidir.

## 9. Aerodinamik Kuvvetler

Dinamik basınç:

$$
q_\infty=\frac{1}{2}\rho_\infty U_\infty^2
$$

Sürükleme ve kaldırma katsayıları:

$$
C_D=\frac{D}{q_\infty A}
$$

$$
C_L=\frac{L}{q_\infty A}
$$

İki boyutlu GENESIS çözücüsü birim açıklık başına
referans alan olarak veter uzunluğunu ve referans
yoğunluğu olarak 1 değerini kullanır.

Kuvvet normalizasyonu:

$$
F_{\mathrm{ref}}=\frac{1}{2}U_\infty^2c
$$

Aerodinamik kuvvetler, akışkan popülasyonları ile
sabit katı sınırlar arasındaki momentum transferinden
hesaplanır.

Bu yaklaşım Newton'un üçüncü hareket yasasıyla
tutarlıdır: Akışkana aktarılan momentumun karşılığı
katıya ters yönde aktarılan momentumdur.

## 10. Sınır Koşulları

Mevcut çözücü aşağıdaki yöntemleri kullanır:

- Sabit katı yüzeylerde halfway bounce-back.
- Enine yönde periyodik sınırlar.
- Girişte belirlenmiş denge popülasyonları.
- Çıkışta komşu iç sütundan popülasyon kopyalama.

Giriş ve çıkış koşulları basitleştirilmiş sayısal
sınır koşullarıdır.

Eğrisel yüzeyler basamaklı katı hücre maskesiyle
temsil edilir.

Sınırların konumu, alan genişliği, çıkış yansımaları
ve geometrik ayrıklaştırma sonuçları etkileyebilir.

## 11. Vortisite

İki boyutlu vortisite:

$$
\omega_z=
\frac{\partial u_y}{\partial x}
-\frac{\partial u_x}{\partial y}
$$

Vortisite, akışkanın yerel dönme davranışını ifade eder.

GENESIS ön sayısal deneylerde silindir arkasında
alternatif girdap kopması davranışı üretmiştir.

Bu gözlem tek başına bağımsız deneysel ölçümlerle
nicel uyumluluğu kanıtlamaz.

## 12. Strouhal Sayısı

Strouhal sayısı salınımlı akışları karakterize eder:

$$
St=\frac{fL}{U}
$$

Burada f girdap kopma frekansıdır.

Frekans tahmini; örnekleme süresine, geçici rejimin
ayıklanmasına, spektral çözünürlüğe ve prob konumuna
bağlıdır.

## 13. Fiziksel Sınırlamalar

Mevcut çözücü aşağıdaki yeteneklere sahip değildir:

- Üç boyutlu akış.
- Bağımsız enerji korunumu denklemi.
- Sıkıştırılabilir şok yakalama yöntemleri.
- RANS veya LES türbülans modelleri.
- Hareketli veya şekil değiştiren katı sınırlar.
- Akışkan-yapı etkileşimi.
- Çok fazlı akış.
- Kavitasyon.
- Yanma.

Deneysel conservative collision operatörü periyodik
test alanında sayısal korunum sapmalarını azaltmıştır.

Operatör henüz ana CFD çözücüsüne entegre edilmemiştir.

Korunum doğruluğu fiziksel doğruluk için gereklidir
ancak tek başına yeterli değildir.

Bağımsız fiziksel doğrulama gereklidir.

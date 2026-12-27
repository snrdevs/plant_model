# Parametre izleme çizelgesi

Her sayı için: nereden geldi, hangi betik buldu, ne kadar güvenilir. "Makale" sütunu `sonuclar/referans/P_v5.mat`, "Zincirin sonucu" bu depodaki betiklerin sıfırdan koşulmuş sonucudur (`sonuclar/plant.mat`). Son sütun, eğitim kayıtları birer birer çıkarıldığında bulunan en küçük ve en büyük değerdir (`s3_belirsizlik`, `p3_belirsizlik`). Aralık zincirin sonucu çevresinde hesaplandı.

Bir parametreyi MATLAB'de okumak için: `p = nihai_parametreler('referans'); p(par_no('Vd'))`

## 1. Valf ve yağ: `3_plant/p2_kapali_cevrim_tanimlama.m`

Veri: 7 yavaş/orta hızlı testin ilk 9 s'si, `tarama_R0` kaydından üç pencere (66-72, 97-101, 138-141 s), `basamak_P_01` ... `04`.

| Ad | Anlam | Birim | Makale | Zincirin sonucu | Kayıt çıkarınca aralık |
|---|---|---|---|---|---|
| `K` | valf debi kazancı | m^3/(s A Pa^0.5) | 3.311e-06 | 3.311e-06 | 3.29e-06 ... 3.34e-06 |
| `x0S` | besleme kenarının sıfırdaki eşdeğer açıklığı (kaçak) | A | 0.0003038 | 0.0003045 | 0.000293 ... 0.000312 |
| `x0R` | dönüş kenarının sıfırdaki eşdeğer açıklığı (kaçak) | A | 0.0004626 | 0.000464 | 0.000447 ... 0.000476 |
| `k` | kapanan kenarda kaçağın azalma katsayısı | - | 0.3995 | 0.3664 | 0.322 ... 0.517 |
| `g0` | sıfırdaki bağıl kazanç (1 = azalma yok) | - | 0.7342 | 0.7979 | 0.745 ... 0.806 |
| `ic` | sıfır civarı kazanç azalmasının akım genişliği | A | 0.002303 | 0.002912 | 0.00242 ... 0.00298 |
| `n` | kazanç azalmasının üssü | - | 1.089 | 1.291 | 0.988 ... 1.35 |
| `a1` | negatif yöndeki büyük açıklık sapması | A | 0.000534 | 0.0005424 | 0.000513 ... 0.000637 |
| `i1` | negatif yöndeki büyük açıklık sapmasının akımı | A | 0.005597 | 0.005564 | 0.0054 ... 0.00577 |
| `w1` | negatif geçişin genişliği | A | 0.0004478 | 0.0003888 | 0.000321 ... 0.00044 |
| `a2` | pozitif yöndeki büyük açıklık sapması | A | 0.0006806 | 0.0006993 | 0.000512 ... 0.000836 |
| `i2` | pozitif geçişin merkez akımı | A | 0.009545 | 0.009814 | 0.00916 ... 0.011 |
| `w2` | pozitif geçişin genişliği | A | 0.00199 | 0.002002 | 0.00179 ... 0.00219 |
| `wv` | valfin doğal açısal frekansı | rad/s | 1537 | 1591 | 1.54e+03 ... 1.6e+03 |
| `Td` | komuttan valfe ölü zaman | s | 0.001071 | 0.001111 | 0.00105 ... 0.00113 |
| `Vd` | oda başına ölü hacim | m^3 | 4.961e-05 | 4.875e-05 | 4.76e-05 ... 4.96e-05 |
| `CT` | piston üzerinden iç sızıntı katsayısı | m^3/(s Pa) | 1.75e-13 | 2.716e-13 | 1.4e-13 ... 3.36e-13 |

Başlangıç değerleri nereden gelir?

| Parametre | Başlangıç değeri | Betik | Veri |
|---|---|---|---|
| `K` | 3,345e-6 | `v1_statik_test` | debi kazancı testi |
| `x0S`, `x0R` | 0,534 mA (ikisi eşit) | `v1_statik_test` | iç kaçak testi |
| `k` | 1,83 | `v1_statik_test` | basınç kazancı testi (elle okunan 193 bar) |
| `g0` ... `w2` | `valf_harita.mat` | `v2_debi_haritasi` | 7 test + R0'ın ilk 150 s'si |
| `Vd` | 46,3 cm³ | `p1_baslangic` | 40 mm basamaklardan sonraki salınımın frekansı |
| `wv`, `Td`, `CT` | büyüklük mertebesi | `p1`, `p2` | üç ayrı başlangıç denenir |

Birlikte yorumlanması gerekenler (ilişki katsayısı ±1'e yakın, veri ikisini ayıramıyor): `x0S`-`x0R` (0,99), `wv`-`Td` (0,96), `k`-`g0` (-0,92). Yani valfin toplam gecikmesi iyi bilinir, bunun ne kadarının frekans, ne kadarının ölü zaman olduğu iyi bilinmez. `CT` en zayıf belirlenen değerdir.

## 2. Sürtünme ve kütle: `2_surtunme/s2_tanimlama.m`

Veri: aynı 7 test (en çok 30 s), aynı üç R0 penceresi, `acik_cevrim_100`, `basamak_P_01` ... `04`.

| Ad | Anlam | Birim | Makale | Zincirin sonucu | Kayıt çıkarınca aralık |
|---|---|---|---|---|---|
| `M` | etkin hareketli kütle | kg | 4.622 | 4.617 | 4.6 ... 4.65 |
| `Fc+` | Coulomb sürtünmesi, +x yönü | N | 16.22 | 16.27 | 15.5 ... 16.5 |
| `Fc-` | Coulomb sürtünmesi, -x yönü | N | 24.69 | 25.05 | 22.5 ... 26 |
| `Fs+` | statik düzey, +x yönü | N | 35.37 | 33.54 | 28.3 ... 49.5 |
| `Fs-` | statik düzey, -x yönü | N | 41.07 | 40.32 | 34.9 ... 54.1 |
| `vs+` | Stribeck hızı, +x yönü | m/s | 0.01942 | 0.02011 | 0.012 ... 0.0252 |
| `vs-` | Stribeck hızı, -x yönü | m/s | 0.03604 | 0.0344 | 0.0214 ... 0.0696 |
| `b+` | viskoz sürtünme, +x yönü | N s/m | 27.48 | 27.37 | 25.7 ... 29 |
| `b-` | viskoz sürtünme, -x yönü | N s/m | 30.38 | 29.9 | 27.4 ... 33 |
| `delta` | Stribeck eğrisinin üssü | - | 1.62 | 1.845 | 0.879 ... 2 |
| `k0` | kaymadan önceki yay katılığı | N/m | 1.474e+06 | 1.485e+06 | 1.06e+06 ... 2.34e+06 |
| `tup` | yağ filminin oluşma zaman sabiti | s | 0.0005058 | 0.003316 | 0.000376 ... 0.00646 |
| `tdn` | yağ filminin boşalma zaman sabiti | s | 0.05042 | 0.01723 | 0.015 ... 0.0756 |

Kütle ve yüksek hızdaki sürtünme (`Fc`, `b`) iyi bilinir. `tup`, `tdn` ve `vs` veriye çok bağlıdır; tek başlarına fiziksel anlam yüklenmemelidir. Aynı betik basınç kanalının gecikmesini de bulur: 0,50 ms (aralık 0,48-0,52 ms).

## 3. Kontrolcü ve ölçüm kanalları: `4_nihai/n1_kontrolcu_tanimlama.m`

| Büyüklük | Değer | Nasıl bulundu |
|---|---|---|
| `Kp` | 5000 %/m (PI testleri), 5400 %/m (P basamakları) | komutun izleme hatasına doğrusal uydurulması |
| `Ki` | 45000 (sinüs, üçgen, R0), 40000 (`genisbant_BB`, 10 mm basamak), 0 (P basamakları) %/(m s) | aynı uydurma |
| Örnekleme | 1 kHz, geri Euler integral, ±%100 doyma | uydurmanın kalan farkı %0,0004'ten az |
| Hız kanalı | konum farkı + 4. derece 100 Hz Butterworth | süzgeç yeniden hesaplanır, fark 0,001 mm/s'den az |

## 4. Aranmayan, sabit alınan değerler

| Büyüklük | Değer | Kaynak |
|---|---|---|
| Etkin alan | 2,0106e-4 m² | piston çapı 34 mm, mil çapı 30 mm |
| Strok | 190,16 mm | silindir verisi |
| Hacim modülü | 1,6e9 Pa | kabul. `Vd` bu kabule bağlıdır: modül değişirse `Vd` de değişir |
| Valf sönüm oranı `zv` | 1 | kabul; serbest bırakmak maliyeti hemen hemen değiştirmedi (TARIHCE, 4. adım) |
| Komuttan akıma | 0,25 mA / % | anma akımı 25 mA = %100 |
| `u_bias` | her kayıt için ayrı | `ortak/kayit_al.m`; valfin sıfır kayması |
| `beta` | -1 | sürtünme yasası seçimi: filmli LuGre |
| `imax`, `bos29` | etkisiz | eski denemelerden kalan yerler |

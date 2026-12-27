# Servo-hidrolik eksenin tanımlanması: veriden modele

Bu depo, silindir + servo valf + kontrolcü modelindeki her sayının **hangi ölçümden, hangi betikle, hangi sırayla** bulunduğunu gösterir. Bütün adımlar yeniden çalıştırılabilir; başka bir klasöre bağımlılık yoktur.

| Belge | Ne anlatır |
|---|---|
| [kitap/kitap.pdf](kitap/kitap.pdf) | **Açıklamalı kitap**: fiziği, yöntemi, kodu ve sınırları sıfırdan anlatır; örnek hesaplar, denemeler, sorular ve yanıtları |
| Bu dosya | Nereden başlanır, her aşama ne yapar, sonuca nasıl bakılır |
| [PARAMETRELER.md](PARAMETRELER.md) | Her parametre: değeri, birimi, betiği, verisi, güvenilirliği |
| [TARIHCE.md](TARIHCE.md) | Son modele gelene kadar denenenler ve neden değiştikleri |

## 1. Hızlı başlangıç

Gerekenler: MATLAB R2023b, Simulink, Optimization, Signal Processing, Statistics, Parallel Computing Toolbox. Kod derlenmiş olarak gelir (`ortak/*.mexw64`). `eksen_sim.m` ya da `surtunme_sim.m` dosyasını değiştirirseniz `ortak/derle.m` ile yeniden derleyin (MATLAB Coder gerekir).

1. MATLAB'de bu klasörü açın.
2. Betikleri aşağıdaki sırayla açıp **F5** ile çalıştırın. Bölüm bölüm (Ctrl+Enter) çalıştırırsanız betik kendi klasörünü bulamayabilir.
3. Her betik sonucu ekrana yazar, `sonuclar/` klasörüne kaydeder. Sonraki betik oradan okur.

Hepsini arka arkaya koşmak için komut satırına `hepsini_calistir` yazın.

## 2. Klasörler

```
veri/ham/          testlerin ham dosyaları (RMC200 .txt, valf tezgâh testi .mat)
veri/kayitlar/     aynı kayıtlar, SI biriminde (29 dosya)
1_valf/            valf modelinin tanımlanması
2_surtunme/        sürtünme modelinin ve kütlenin tanımlanması
3_plant/           valf + yağ parametrelerinin kapalı çevrimde tanımlanması
4_nihai/           kontrolcü, nihai model, test verileriyle uyum, Simulink modeli
5_mrac_aktarim/    başka projeye taşınacak bağımsız Simulink modeli ve tek parametre betiği
ortak/             benzetim ve arama fonksiyonları (bütün aşamalar kullanır)
sonuclar/          betiklerin çıktısı;  referans/ : makaledeki dondurulmuş değerler
kitap/             açıklamalı kitap (LaTeX kaynağı, şekil betiği, PDF)
tarihce/           ilk çalışmanın özgün betikleri ve ara sonuçları (arşiv, buradan çalışmaz)
```

## 3. İşin mantığı

```
tezgâh testi ──► v1: K, x0, k ─┐
hareket kayıtları ──► v2: debi eğrisi ─┤
                                       ├─► p1: başlangıç ─► p2: kapalı çevrim araması ─► 17 valf ve yağ parametresi ─┐
basınç + konum ──► s1 ─► s2: sürtünme, kütle ─┘  (p2'de değişmez)                                                     ├─► n3: 27 testle uyum
kayıtlar ──► n1: PI denklemi, Kp, Ki, ölçüm kanalları ────────────────────────────────────────────────────────────────┘
```

Neden bu sıra? Sürtünme ve kütle, basınç ve konum ölçümünden **valf modeline gerek kalmadan** bulunur. Önce onları sabitlemek, valfin hatasının sürtünmeye sızmasını önler. Valf ve yağ ise tek tek ölçülemez; birlikte, testteki kontrolcüyle benzetilerek aranır.

Kayıtlar ikiye ayrılır. **Eğitim** kayıtları parametre aramada kullanılır. **Ayrılmış** kayıtlar yalnız sonunda karşılaştırılır. Liste `ortak/test_listesi.m` içindedir.

## 4. Aşamalar

### 0. Veri: `veri/v0_ham_veriyi_cevir.m`
Ham `.txt` dosyalarını SI birimine çevirir. Sonuçlar hazırdır; yalnız yeni bir test eklerken gerekir. Kayıtlardaki alanlar: `t` zaman, `r` referans, `x` konum, `v` hız, `u` komut (%), `pA pB ps pr` basınçlar (Pa), `Kp Ki`.

### 1. Valf
| Betik | Ne yapar | Ne görmelisiniz |
|---|---|---|
| `v1_statik_test` | Debi kazancı testinden **K**, iç kaçaktan **x0**, basınç kazancından **k** | K = 3,345e-6; x0 = 0,534 mA; k = 1,83 |
| `v2_debi_haritasi` | Piston hareketinden gerçek debiyi hesaplar, statik modelden sapmasını bulur | Sapma ±0,5 mA; düzeltmeyle fark 0,39 mA'dan 0,04 mA'ya iner |

`valf_harita.png` şekli, valfe neden iki ek terim konduğunu gösterir: sıfır civarında kazanç düşüktür (g0, ic, n), yaklaşık -6 mA ve +9 mA'dan sonra debi beklenenden fazladır (a1, i1, w1, a2, i2, w2).

Dikkat: `k` tek başına güvenilir değildir. Basınç kazancı eğrisinin gidiş ve dönüşü ayrı olduğundan 193 bar değeri elle okunmuştur. Bu yüzden v1 ve v2'nin değerleri **son değer değil, 3. aşamanın başlangıcıdır**.

### 2. Sürtünme ve kütle
Kuvvet dengesi: `sürtünme = A*(pA-pB) - M*ivme`.

| Betik | Ne yapar | Ne görmelisiniz |
|---|---|---|
| `s1_ilk_degerler` | Basamaklardan kütle, yavaş kaymadan sürtünme eğrisi (basit hesap) | M = 4,65 kg |
| `s2_tanimlama` | Dört yasayı aynı veriyle tanımlar, her birini 5 ayrı başlangıçtan | Maliyet: statik 61,2; LuGre 38,1; **filmli LuGre 33,2**; elasto-plastik 35,7 |
| `s3_belirsizlik` | Kayıtları birer birer çıkarıp yeniden arar | M %1 içinde sabit; film süreleri çok oynak |

Seçim: eğitim maliyeti en düşük olan ve 10 mm basamakta en az fark veren yasa, filmli LuGre'dir. Elasto-plastik yasa yavaş ayrılmış testlerde biraz daha iyidir (2,75'e karşı 3,03 N); aradaki fark küçüktür.

### 3. Plant parametreleri
| Betik | Ne yapar |
|---|---|
| `p1_baslangic` | 1. ve 2. aşamanın sonuçlarını toplar. Ölü hacmi basamak sonrası salınımın frekansından (yaklaşık 104 Hz) hesaplar |
| `p2_kapali_cevrim_tanimlama` | Modeli testteki referans ve PI ile koşar; konum, hız, hidrolik kuvvet ve ortalama basınç farkını en aza indiren 17 parametreyi arar |
| `p3_belirsizlik` | Kayıt çıkararak yeniden arar, birbirini telafi eden parametreleri gösterir |

`p2` üç ayrı başlangıçtan arar. **Hepsi aynı yere varmaz**: bazıları yerel bir çukurda kalır (maliyet 9,3 ve 9,6). En düşük maliyetli olan alınır.

Zincirin makaledeki değerleri verip vermediği iki yolla sınandı:

| `p1` içindeki `surtunme_kaynak` | p2'nin maliyeti | Makaledeki değerlerin maliyeti | Sonuç |
|---|---|---|---|
| `'referans'` | 8,5995 | 8,5997 | Aynı çözüm: 17 parametreden 15'i %1 içinde; wv %1,04, CT %9 farklı |
| `'yeni'` (varsayılan) | 8,858 | 8,600 | Yakın çözüm: K, x0, Vd, i1 %2 içinde; ic, n, CT gibi zayıf belirlenenler %18-55 farklı |

İkinci satırdaki fark sürtünmeden gelir. s2 makaledekiyle neredeyse aynı maliyete (33,21 / 33,19) biraz farklı değerlerle varır. Test verileriyle uyum iki durumda da hemen hemen aynıdır (aşağıda).

### 4. Nihai plant + kontrolcü
| Betik | Ne yapar | Ne görmelisiniz |
|---|---|---|
| `n1_kontrolcu_tanimlama` | Kp, Ki'yi ve hız süzgecini kayıtlardan çıkarır | Kp 5000 ya da 5400; Ki 45000, 40000 ya da 0; kalan fark %0,0004'ten az |
| `n2_cozum_dogrulama` | MATLAB = Simulink mi, adım yeterince küçük mü? | Sürekli testlerde en çok 5 µm, basamaklarda en çok 62 µm |
| `n3_test_uyumu` | 27 testle karşılaştırma, çizelge ve şekil | Aşağıdaki çizelge |
| `n4_parca_cikarma` | Her model parçası gerekli mi? | Valf gecikmesi çıkınca 10 mm basamakta basınç farkı 0,85'ten 114 bara çıkar |
| `n5_simulink_hazirla` | Simulink modelini Run'a hazırlar | |
| `n6_simulink_karsilastir` | Run'dan sonra ölçümle aynı grafiğe çizer | 1 Hz sinüste 37,6 µm |

Test verileriyle uyum (RMS farkların ortancası; konum µm / hız mm/s / yük basıncı bar):

| Grup | Makaledeki değerler | Zincirin sıfırdan bulduğu değerler |
|---|---|---|
| Sinüs, üçgen (eğitim) | 17 / 0,71 / 0,23 | 20 / 0,75 / 0,24 |
| Sinüs, üçgen (ayrılmış) | 38 / 1,00 / 0,22 | 35 / 1,06 / 0,21 |
| 40 mm basamak (eğitim) | 47 / 5,98 / 1,20 | 46 / 6,23 / 1,20 |
| 80-160 mm basamak (ayrılmış) | 84 / 5,83 / 1,25 | 82 / 6,01 / 1,21 |
| 10 mm basamak, PI (ayrılmış) | 23 / 6,33 / 0,85 | 25 / 7,30 / 0,94 |

Benzetim ölçümden dört şey alır: referans, besleme/dönüş basıncı, ilk durum ve valfin sıfır kayması. Sıfır kayması (`u_bias`) **her kaydın kendisinden** hesaplanan tek bir sabittir; ayrılmış testlerde de böyledir. Konum, hız, basınç ve komut modelin kendi hesabıdır.

Hangi değerlerin kullanılacağını `n2`-`n5` içindeki `kaynak` satırı belirler: `'referans'` makaledeki, `'yeni'` sizin p2 sonucunuz.

## 5. Simulink'te kendiniz koşmak
1. `4_nihai/n5_simulink_hazirla.m` içinde `test`, `Kp_elle`, `r_elle` gibi seçimleri yapın, F5.
2. Açılan `plantModel_nihai` modelinde **Run**.
3. `n6_simulink_karsilastir.m`, F5.

Bu üç adımın arasında başka betik çalıştırmayın; `K`, `k` gibi model değişkenleri değişebilir.

Test adları: `ucgen_10mmps`, `ucgen_20mmps`, `ucgen_30mmps`, `ucgen_40mmps`, `ucgen_50mmps`, `ucgen_60mmps_1`, `ucgen_60mmps_2`, `sinus_0p2Hz`, `sinus_0p5Hz`, `sinus_1Hz`, `sinus_1p5Hz`, `sinus_2Hz`, `tarama_R0`, `genisbant_BB`, `basamak_PI_10mm`, `basamak_P_01_arti_40mm` ... `basamak_P_12_arti_80mm`.

## 6. Süreci öğrenmek için denemeler
| Deneme | Nerede | Ne öğretir |
|---|---|---|
| `basamak_agirlik = 1` (ve `cikti = 'deneme.mat'`) | p2 | Sızıntı 1,07e-12'ye çıkar, 10 mm basamakta basınç farkı 0,86'dan 2,72 bara büyür: salınım fazla söner |
| `surtunme_kaynak = 'referans'` | p1, sonra p2 | Makaledeki 17 değere varırsınız |
| `secilen = 2` | s2 | Yalnız sürtünme sonucunu değiştirir. 3. aşama hep filmli yasayı benzetir; bu denemeyi p1'e taşımayın |
| `p_n5(par_no('Vd')) = 1.5e-5` | n5, sonra Run | Salınım frekansı ölü hacimle nasıl değişir |

## 7. Süreler
12 işçili paralel havuzla ölçüldü: v1, v2 ve n1 birlikte 1 dakikadan az; s2 1-2, s3 yaklaşık 5, p2 1-3,5, p3 yaklaşık 3 dakika; n2 yaklaşık 1 dakika, n3 ve n4 onar saniye. `hepsini_calistir` toplam 5 dakika dolayındadır. Havuzun ilk açılışı ve Simulink modelinin ilk derlenmesi buna eklenir.

## 8. Git
Bu klasör kendi başına bir git deposudur; üstteki `phdMain` deposundan bağımsızdır. `.gitignore`, 50 MB'tan büyük iki ham dosyayı (`20260107_tarama_R0.txt`, `20260326_genisbant_BB.txt`) dışarıda bırakır; onların çevrilmiş hali `veri/kayitlar` içinde olduğundan betikler yine çalışır. Bu iki dosya GitHub'da yoktur, yedeğini ayrıca saklayın.

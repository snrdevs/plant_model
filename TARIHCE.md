# Son modele nasıl gelindi?

Özgün betikler `tarihce/betikler`, ara sonuçlar `tarihce/sonuclar` içindedir. Bunlar yalnız okumak içindir: ilk çalışmanın klasör düzenine bağlı olduklarından buradan çalışmazlar. Ana klasördeki betikler aynı işi baştan yapan, açıklamalı sürümdür. Benzetim kodu eskisiyle aynı sonucu verir (konum farkı 1e-11 µm'den az).

| Adım | Özgün betik | Ne denendi | Ne görüldü, ne değişti |
|---|---|---|---|
| 1 | `servoValfModeli.m` | Tezgâh testinden K, x0, k | Statik valf modeli. Bugün `v1_statik_test` |
| 2 | `c1_friction` | Sürtünme, yalnız yavaş ve orta hızlı testlerle | İlk sürtünme yasası; hızlı hareket verisi yoktu |
| 3 | `c2_fit`, `c3_fit` | Valf ve yağ, kapalı çevrimde | Yalın valfle maliyet 4,27; sürtünme de serbest bırakılınca 3,97; **sıfır civarı kazanç azalması** eklenince 3,16. Terim modele girdi |
| 4 | `c4_fit` | R0 taramasından üç pencere eklendi | Büyük açıklıkta debi tutmadı. **Büyük açıklık terimi** maliyeti 16,05'ten 13,55'e indirdi. Valf sönüm oranını serbest bırakmak yalnız 13,54 yaptı, bu yüzden 1'de tutuldu |
| 5 | `c5_fit`, `c6_fit` | Büyük açıklık teriminin iki yönü ayrıldı | v4 modeli (`P_v4.mat`) |
| 6 | `c7_friction`, `c8_fit` | Hızlı veri eklendi: açık çevrim koşusu, R0 pencereleri, 40 mm basamaklar | Bugünkü `s2` ve `p2`'nin temeli. İlk sonuçta basamakların maliyetteki ağırlığı düşüktü (`P_v5_lowstepweight.mat`) |
| 7 | `g1_damp`, `g2_joint`, `g3_heldout` | Basamak sonrası hız ve basınç salınımı modelde fazla sönüyordu | Neden: düşük ağırlıkla arama, sızıntıyı gereğinden büyük seçiyordu. **Ağırlık 1'den 5'e çıkarıldı**, sızıntı yaklaşık 1,1e-12'den 1,75e-13'e indi. Son model: `P_v5.mat` |
| 8 | `c9_rate` | Makaraya hız sınırı eklendi | İyileşme olmadı, kullanılmadı |

7. adımı kendiniz görebilirsiniz: `p2` içinde `basamak_agirlik = 1` yapın. Bu depodaki koşuda sızıntı 1,07e-12, 10 mm basamaktaki fark 48,5 µm / 18,6 mm/s / 2,72 bar oldu; ağırlık 5 iken 23,4 µm / 6,4 mm/s / 0,86 bar.

**Maliyetleri adımlar arasında karşılaştırmayın.** 3., 4. ve 6. adımlarda veri ve ağırlıklar değiştiği için sayılar yalnız kendi satırlarında anlamlıdır.

**Dürüst bir not:** 7. adımdaki ağırlık, basamak grafiklerine bakıldıktan sonra değiştirildi. 10 mm basamak son aramada kullanılmadı, ama bu karar onun da görüldüğü bir grafiğe dayanır. O test bu yüzden tam bağımsız bir kanıt sayılmamalıdır.

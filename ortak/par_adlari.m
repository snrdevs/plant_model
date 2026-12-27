function T = par_adlari()
% PAR_ADLARI  Benzetimin kullandığı 34 elemanlı p vektörünün sözlüğü.
%
% Her satır bir parametre: ad, birim, anlam, hangi aşamada bulunduğu.
% Satırın sırası, parametrenin p içindeki sıra numarasıdır; SIRAYI DEĞİŞTİRMEYİN.
%
% Örnek : disp(par_adlari)          sözlüğün tamamı
%         p(par_no('K'))            bir parametrenin değeri

%   ad       birim     anlam                                                         aşama
L = {'K'     ,'m^3/(s A Pa^0.5)','valf debi kazancı'                                   ,'1 (başlangıç), 3'
     'x0S'   ,'A'      ,'besleme kenarının sıfırdaki eşdeğer açıklığı (kaçak)'         ,'1 (başlangıç), 3'
     'x0R'   ,'A'      ,'dönüş kenarının sıfırdaki eşdeğer açıklığı (kaçak)'           ,'1 (başlangıç), 3'
     'k'     ,'-'      ,'kapanan kenarda kaçağın azalma katsayısı'                     ,'1 (başlangıç), 3'
     'wv'    ,'rad/s'  ,'valfin doğal açısal frekansı'                                 ,'3'
     'zv'    ,'-'      ,'valfin sönüm oranı (1 alındı, aranmadı)'                      ,'kabul'
     'Td'    ,'s'      ,'komuttan valfe ölü zaman'                                     ,'3'
     'i1'    ,'A'      ,'negatif yöndeki büyük açıklık sapmasının akımı'               ,'1 (başlangıç), 3'
     'g0'    ,'-'      ,'sıfırdaki bağıl kazanç (1 = azalma yok)'                      ,'1 (başlangıç), 3'
     'ic'    ,'A'      ,'sıfır civarı kazanç azalmasının akım genişliği'               ,'1 (başlangıç), 3'
     'n'     ,'-'      ,'kazanç azalmasının üssü'                                      ,'1 (başlangıç), 3'
     'Vd'    ,'m^3'    ,'oda başına ölü hacim'                                         ,'3'
     'CT'    ,'m^3/(s Pa)','piston üzerinden iç sızıntı katsayısı'                     ,'3'
     'M'     ,'kg'     ,'etkin hareketli kütle'                                        ,'2'
     'Fc+'   ,'N'      ,'Coulomb sürtünmesi, +x yönü'                                  ,'2'
     'Fc-'   ,'N'      ,'Coulomb sürtünmesi, -x yönü'                                  ,'2'
     'Fs+'   ,'N'      ,'statik düzey, +x yönü'                                        ,'2'
     'Fs-'   ,'N'      ,'statik düzey, -x yönü'                                        ,'2'
     'vs+'   ,'m/s'    ,'Stribeck hızı, +x yönü'                                       ,'2'
     'vs-'   ,'m/s'    ,'Stribeck hızı, -x yönü'                                       ,'2'
     'b+'    ,'N s/m'  ,'viskoz sürtünme, +x yönü'                                     ,'2'
     'b-'    ,'N s/m'  ,'viskoz sürtünme, -x yönü'                                     ,'2'
     'delta' ,'-'      ,'Stribeck eğrisinin üssü'                                      ,'2'
     'k0'    ,'N/m'    ,'kaymadan önceki yay katılığı'                                 ,'2'
     'tup'   ,'s'      ,'yağ filminin oluşma zaman sabiti'                             ,'2'
     'tdn'   ,'s'      ,'yağ filminin boşalma zaman sabiti'                            ,'2'
     'beta'  ,'-'      ,'sürtünme yasası: -1 = filmli LuGre, 0..1 = elasto-plastik oran','seçim'
     'imax'  ,'A/s'    ,'makara hız sınırı (0 = kapalı; denendi, iyileştirmedi)'       ,'kullanılmıyor'
     'bos29' ,'-'      ,'eski modelden kalan yer; benzetimde etkisiz'                  ,'kullanılmıyor'
     'a1'    ,'A'      ,'negatif yöndeki büyük açıklık sapması'                        ,'1 (başlangıç), 3'
     'w1'    ,'A'      ,'negatif geçişin genişliği'                                    ,'1 (başlangıç), 3'
     'a2'    ,'A'      ,'pozitif yöndeki büyük açıklık sapması'                        ,'1 (başlangıç), 3'
     'i2'    ,'A'      ,'pozitif geçişin merkez akımı'                                 ,'1 (başlangıç), 3'
     'w2'    ,'A'      ,'pozitif geçişin genişliği'                                    ,'1 (başlangıç), 3'};

siraNo = table((1:34)', 'VariableNames', {'no'});
T = [siraNo, cell2table(L, 'VariableNames', {'ad','birim','anlam','asama'})];
end

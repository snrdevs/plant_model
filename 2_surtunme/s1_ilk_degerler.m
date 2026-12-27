% S1_ILK_DEGERLER  Kütleyi ve sürtünme eğrisini ölçümden, basit hesapla bulur.
%
% NEDEN GEREKLİ?
%   s2 betiği sürtünme parametrelerini bir arama ile bulur. Arama iyi bir
%   başlangıç noktası ister. Bu betik o başlangıç noktasını hesaplar.
%   Buradaki değerler kaba tahmindir; asıl değerler s2'de bulunur.
%
% TEMEL DENKLEM (pistonun kuvvet dengesi)
%   hidrolik kuvvet = atalet kuvveti + sürtünme kuvveti
%   A*(pA-pB)       = M*a            + Ff(v)
%
% ADIMLAR
%   1) Hızlı testler (40 mm basamak) : atalet büyük   -> M ve tp bulunur
%   2) Yavaş testler (sinüs, üçgen)  : atalet küçük   -> Ff(v) eğrisi ölçülür
%   3) Ff(v) eğrisi                  : doğru uydurma  -> Fc, Fs, b bulunur
%   4) Hepsi p0 vektörüne yazılır ve kaydedilir
%   5) Ölçüm ile ilk tahmin aynı grafikte çizilir
%
% Girdi : veri/kayitlar içindeki test kayıtları (surtunme_verisi hazırlar)
% Çıktı : sonuclar/surtunme_ilk.mat  (p0: ilk parametreler, B: ölçülen eğri)
%         sonuclar/surtunme_ilk.png

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));   % deponun ana klasörü
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

% kayitlar(j) alanları:
%   .v [m/s] hız,  .a [m/s^2] ivme,  .j [m/s^3] ivmenin türevi
%   .F [N]   hidrolik kuvvet A*(pA-pB)
%   .m       kullanılacak örnekler (true/false)
kayitlar = surtunme_verisi();

basamakKayitlari = 16:19;                                  % dört adet 40 mm basamak
yavasKayitlar    = 1:7;                                    % 4 üçgen + 3 sinüs testi
acikCevrimKaydi  = 14;                                     % sabit hızlı açık çevrim testi

%% 1) KÜTLE VE BASINÇ GECİKMESİ
% Basınç ölçümü tp kadar geç gelir. Bu yüzden ölçülen kuvvet, tp kadar önceki
% ivmeye karşılık gelir:
%   a(t-tp) ~ a(t) - tp*j(t)
%
% Kuvvet dengesi böylece bilinmeyenlere göre doğrusal olur:
%   F = M*a + (M*tp)*(-j) + b*v + Fc*isaret(v) + sabit
%
% Her örnek bir denklem verir. Hepsi alt alta yazılır:
%   kuvvet = terimler * katsayilar
terimler = [];                                             % her satır bir örnek, her sütun bir terim
kuvvet   = [];                                             % [N] her örnekte ölçülen kuvvet

enDusukHiz = 0.01;                                         % [m/s] daha yavaş örnekler atılır (işaret(v) belirsizleşir)

for j = basamakKayitlari
    kayit = kayitlar(j);
    sec   = kayit.m & abs(kayit.v) > enDusukHiz;           % kullanılacak örnekler

    a = kayit.a(sec);
    turev_a = kayit.j(sec);
    v = kayit.v(sec);

    yeniSatirlar = [a, -turev_a, v, sign(v), ones(size(v))];
    terimler = [terimler; yeniSatirlar];                   %#ok<AGROW>
    kuvvet   = [kuvvet; kayit.F(sec)];                     %#ok<AGROW>
end

katsayilar = terimler \ kuvvet;                            % en küçük kareler çözümü

M  = katsayilar(1);                                        % [kg] etkin kütle
tp = katsayilar(2) / M;                                    % [s]  basınç gecikmesi (2. katsayı M*tp'dir)
% Kalan üç katsayı (b, Fc, sabit) burada kullanılmaz: sürtünme 2. ve 3. adımda
% yavaş testlerden bulunur, çünkü orada ataletin etkisi çok daha küçüktür.

fprintf('Basamaklardan: M = %.2f kg, tp = %.2f ms\n', M, 1e3*tp);

%% 2) SÜRTÜNME EĞRİSİNİN ÖLÇÜLMESİ
% 2a) Hızın neredeyse sabit olduğu örnekler toplanır.
%     Sürtünme = hidrolik kuvvet - atalet kuvveti
tumHizlar      = [];                                       % [m/s]
tumSurtunmeler = [];                                       % [N]

for j = [yavasKayitlar, acikCevrimKaydi]
    kayit = kayitlar(j);

    if j == acikCevrimKaydi
        % İvme sınırı [m/s^2] burada daha geniştir: 0,15 ile yalnız 89 örnek
        % kalırdı, 5 ile 275 örnek kalır. Atalet kuvveti aşağıda çıkarılır.
        sec = kayit.m & abs(kayit.a) < 5;
    else
        sec = kayit.m & abs(kayit.a) < 0.15 ...            % ivme çok küçük [m/s^2]
                      & abs(kayit.v) > 2e-3;               % piston gerçekten hareket ediyor [m/s]
    end

    tumHizlar      = [tumHizlar; kayit.v(sec)];                              %#ok<AGROW>
    tumSurtunmeler = [tumSurtunmeler; kayit.F(sec) - M*kayit.a(sec)];        %#ok<AGROW>
end

% 2b) Örnekler hız aralıklarına ayrılır. Her aralık tek noktaya indirilir.
%     Ortalama yerine ortanca (median) alınır: aykırı örneklerden az etkilenir.
hizSinirlari = [2 3.5 5 7.5 11.5 18 27 37 47 57 75 105 ...
                170 270 420 700 1000 1400] * 1e-3;         % [m/s] aralık sınırları (mm/s -> m/s)
enAzOrnek = 40;                                            % aralıkta bundan çok örnek yoksa nokta alınmaz

B = [];                                                    % sütunlar: hız [m/s], sürtünme [N], örnek sayısı

for yon = [1 -1]                                           % +1: +x yönü,  -1: -x yönü
    for i = 1:numel(hizSinirlari)-1
        buYondekiHiz = yon * tumHizlar;                    % bu yöndeki hareket pozitif olur
        sec = buYondekiHiz >  hizSinirlari(i) & ...
              buYondekiHiz <= hizSinirlari(i+1);

        if nnz(sec) > enAzOrnek
            B = [B; median(tumHizlar(sec)), median(tumSurtunmeler(sec)), nnz(sec)]; %#ok<AGROW>
        end
    end
end

disp(array2table(B, 'VariableNames', {'hiz_mps','surtunme_N','ornek'}));

%% 3) EĞRİDEN Fc, Fs VE b
% Sürtünme eğrisinin iki bölgesi vardır:
%   yüksek hız : Ff = Fc + b*v   (düz çizgi; Fc kesişim, b eğim)
%   düşük hız  : kuvvet Fc'nin üstüne, Fs'ye doğru çıkar (Stribeck etkisi)
% İki yönün sürtünmesi farklıdır, bu yüzden hesap yön yön yapılır.
Fc = zeros(1,2);                                           % [N]     Coulomb sürtünmesi     (1: +x, 2: -x)
Fs = zeros(1,2);                                           % [N]     kalkış sürtünmesi      (1: +x, 2: -x)
b  = zeros(1,2);                                           % [N s/m] viskoz sürtünme        (1: +x, 2: -x)
yonler = [1 -1];

dogruBaslangici = 0.03;                                    % [m/s] bu hızın üstünde eğri düz çizgi sayılır

for q = 1:2
    yon = yonler(q);

    % Bu yönün noktaları, hız ve kuvvet pozitif yazılarak
    buYon       = yon*B(:,1) > 0;
    egriHiz     = yon * B(buYon,1);                        % [m/s]
    egriKuvvet  = yon * B(buYon,2);                        % [N]

    % Yüksek hız noktalarına doğru uydur: kuvvet = Fc + b*hız
    hizli = egriHiz > dogruBaslangici;
    dogru = [ones(nnz(hizli),1), egriHiz(hizli)] \ egriKuvvet(hizli);
    Fc(q) = dogru(1);
    b(q)  = dogru(2);

    % Fs: en düşük hız noktasındaki kuvvet. Fs, Fc'den büyük olmalıdır;
    % ölçüm bunu göstermiyorsa Fc + 2 N alınır.
    Fs(q) = max(egriKuvvet(1), Fc(q) + 2);
end

fprintf('Fc+ %.1f  Fc- %.1f  Fs+ %.1f  Fs- %.1f N | b+ %.1f  b- %.1f N s/m\n', Fc, Fs, b);

%% 4) İLK PARAMETRE VEKTÖRÜ VE KAYIT
% Aşağıdaki altı değer bu betikte ölçülmez. Yalnız büyüklük mertebesi verilir;
% s2 araması bunları düzeltir.
vs    = [0.01 0.01];                                       % [m/s] Stribeck hızı (1: +x, 2: -x)
delta = 1;                                                 % [-]   Stribeck eğrisinin üssü
k0    = 3e6;                                               % [N/m] temas (kıl) sertliği
tup   = 3e-3;                                              % [s]   yağ filminin oluşma süresi
tdn   = 0.06;                                              % [s]   yağ filminin kaybolma süresi
beta  = 0.3;                                               % [-]   elasto-plastik yasanın eşik oranı

% SIRA DEĞİŞTİRİLMEMELİDİR: s2 ve surtunme_artik değerleri sıra numarasıyla okur.
%      1-2 3-4 5-6 7-8 9     10 11  12  13 14   15
p0 = [ Fc  Fs  vs  b   delta k0 tup tdn M  beta tp ];

save(fullfile(Y.sonuc,'surtunme_ilk.mat'), 'p0', 'B');     % s2 bu dosyayı okur

%% 5) GRAFİK: ÖLÇÜM VE İLK TAHMİN
sekil = figure('Color','w', 'Position',[100 100 700 380]);
plot(1e3*B(:,1), B(:,2), 'ko');                            % ölçülen noktalar
hold on; grid minor;

hizEkseni = linspace(0, 1.4, 2000);                        % [m/s]
for q = 1:2
    % Stribeck eğrisi (delta = 1): Ff = Fc + (Fs-Fc)*exp(-v/vs) + b*v
    tahmin = Fc(q) + (Fs(q)-Fc(q))*exp(-hizEkseni/vs(q)) + b(q)*hizEkseni;
    plot(yonler(q)*1e3*hizEkseni, yonler(q)*tahmin, 'b');
end

xlabel('v (mm/s)');
ylabel('F_f (N)');
title('Kararlı kayma sürtünmesi');
legend('ölçüm (aralık ortancası)', 'ilk tahmin', 'Location','southeast');
exportgraphics(sekil, fullfile(Y.sonuc,'surtunme_ilk.png'), 'Resolution',150);

% P2_KAPALI_CEVRIM_TANIMLAMA  Valf ve yağın 17 parametresini kapalı çevrimde bulur.
%
% YÖNTEM
%   Plant ve kontrolcü birlikte, testteki referansla benzetilir. Benzetim ile ölçüm
%   arasındaki konum, hız, hidrolik kuvvet ve ortalama basınç farkı küçültülür
%   (artik_hesapla.m). Aramayı gauss_newton.m yapar.
%   Sürtünme ve kütle 2. aşamadan alınır ve burada DEĞİŞMEZ.
%
% ADIMLAR
%   1) Başlangıç değerleri, arama ayarları ve kayıtlar yüklenir
%   2) Üç ayrı başlangıçtan arama yapılır
%   3) En iyi sonuç makaledeki değerlerle karşılaştırılır
%   4) Kayıt
%
% Girdi : sonuclar/plant_baslangic.mat (p1) ve 14 eğitim kaydı
% Çıktı : sonuclar/plant.mat ve plant_parametreleri.csv
% Süre  : 12 çekirdekte birkaç dakika. Parallel Computing Toolbox yoksa çalışır ama çok uzun sürer.

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% SEÇİMLER
basamak_agirlik = 5;                                       % [-] 5: son model. 1: ilk deneme (salınımı fazla
                                                           %     söndürür; TARIHCE.md, 6. adım)
valfBaslangici = [1400  1.0e-3                             % üç ayrı başlangıç:
                  3000  1.7e-3                             %   valf frekansı [rad/s], ölü zaman [s]
                   900  0.5e-3];
itmax = 40;                                                % bir aramadaki en çok yineleme
cikti = 'plant.mat';                                       % sonuç dosyası. Deneme yaparken adını değiştirin
                                                           % ki asıl sonuç kalsın (ör. 'deneme.mat')

%% 1) BAŞLANGIÇ, AYARLAR, KAYITLAR
p1 = load(fullfile(Y.sonuc,'plant_baslangic.mat'));
[id, olcek, alt, ust] = arama_ayari;
TR = egitim_kayitlari(basamak_agirlik);

%% 2) ARAMA
baslangicSayisi = size(valfBaslangici, 1);
J  = zeros(1, baslangicSayisi);                            % her aramanın maliyeti
PS = zeros(baslangicSayisi, 34);                           % her aramanın bulduğu parametreler
valfNo = par_no({'wv','Td'});
oynatma = .2;                                              % 2. ve 3. başlangıçta öbür değerler %20 oynatılır
rng(4);                                                    % rastgele sayılar her koşuda aynı olsun
sure = tic;

for b = 1:baslangicSayisi
    p = p1.p_baslangic;
    p(valfNo) = valfBaslangici(b,:);

    if b > 1
        i = setdiff(id, valfNo);
        p(i) = p(i).*(1 + oynatma*randn(1,numel(i)));
    end
    p(id) = min(ust(id), max(alt(id), p(id)));             % sınırların içine çek

    [PS(b,:), J(b)] = gauss_newton(p, id, olcek, alt, ust, TR, itmax);

    % Maliyeti yüksek kalan arama yerel bir çukura takılmıştır
    fprintf('Başlangıç %d: maliyet %.4f (%.0f s)\n', b, J(b), toc(sure));
end

[~, enIyi] = min(J);
p_plant = PS(enIyi,:);

%% 3) MAKALEDEKİ DEĞERLERLE KARŞILAŞTIRMA
ref = load(fullfile(Y.ref,'P_v5.mat'));
r   = artik_hesapla(ref.p5, TR);
fprintf('Referans parametrelerin aynı veriyle maliyeti: %.4f\n', r'*r);

T = par_adlari;
T = T(id, {'ad','birim','anlam'});
T.baslangic  = p1.p_baslangic(id)';
T.bulunan    = p_plant(id)';
T.referans   = ref.p5(id)';
T.fark_yuzde = 100*(T.bulunan./T.referans - 1);
disp(T(:, {'ad','baslangic','bulunan','referans','fark_yuzde'}));

%% 4) KAYIT
writetable(T, fullfile(Y.sonuc, strrep(cikti,'.mat','_parametreleri.csv')));
save(fullfile(Y.sonuc,cikti), 'p_plant', 'PS', 'J', 'basamak_agirlik');   % 4. aşama 'yeni' seçilirse bunu okur

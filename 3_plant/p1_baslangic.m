% P1_BASLANGIC  Kapalı çevrim aramasının başlangıç değerlerini toplar.
%
% NEDEN GEREKLİ?
%   p2, 17 parametreyi birlikte arar. Başlangıç noktası çözüme yakın olmalıdır.
%   Bu betik 1. ve 2. aşamanın sonuçlarını tek bir vektörde (p, 34 eleman) birleştirir
%   ve ölü hacmi basamak sonrası salınımın frekansından hesaplar.
%
% ADIMLAR
%   1) Önceki aşamaların sonuçları p'ye yazılır
%   2) Ölü hacim salınım frekansından bulunur
%   3) Ölçülmeyenler için büyüklük mertebesi verilir
%   4) Çizelge ve kayıt
%
% Girdi : sonuclar/valf_statik.mat (v1), valf_harita.mat (v2), surtunme.mat (s2)
% Çıktı : sonuclar/plant_baslangic.mat

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% SEÇİM: sürtünme ve kütle nereden alınsın?
%   'yeni'     : s2'nin sonucu
%   'referans' : makaledeki sürtünme (p2 o zaman makaledeki valf değerlerine varır)
surtunme_kaynak = 'yeni';

%% 1) ÖNCEKİ AŞAMALARDAN GELEN DEĞERLER
v1 = load(fullfile(Y.sonuc,'valf_statik.mat'));            % K, x0, k
v2 = load(fullfile(Y.sonuc,'valf_harita.mat'));            % debi eğrisinin düzeltmesi
s2 = load(fullfile(Y.sonuc,'surtunme.mat'));               % sürtünme ve kütle

if strcmp(surtunme_kaynak, 'referans')
    ref = load(fullfile(Y.ref,'surtunme_v5.mat'));
    pSurtunme = ref.P{3};
else
    pSurtunme = s2.p_surtunme;
end

p = zeros(1,34);                                           % bütün plant parametreleri (sözlük: par_adlari.m)

% Valf tezgâh testi. Besleme ve dönüş kenarının kaçağı başta eşit alınır.
p(par_no('K'))   = v1.K;
p(par_no('x0S')) = v1.x0;
p(par_no('x0R')) = v1.x0;
p(par_no('k'))   = v1.k;

% Düzenekteki debi haritası
haritaAdlari = {'g0','ic','n','a1','i1','w1','a2','i2','w2'};
for i = 1:numel(haritaAdlari)
    p(par_no(haritaAdlari{i})) = v2.(haritaAdlari{i});
end

% Sürtünme ve kütle (3. aşamada DEĞİŞMEZ)
surtunmeAdlari = {'Fc+','Fc-','Fs+','Fs-','vs+','vs-','b+','b-','delta','k0','tup','tdn'};
p(par_no(surtunmeAdlari)) = pSurtunme(1:12);
p(par_no('M'))    = pSurtunme(13);                         % [kg]
p(par_no('beta')) = -1;                                    % sürtünme yasası: filmli LuGre

%% 2) ÖLÜ HACİM: basamak sonrası salınımın frekansından
% Sıkışan yağ bir yay gibidir. Kütleyle birlikte şu frekansta salınır:
%   f = (1/2pi)*sqrt(2*BE*A^2/(M*V0)),   V0 = A*L/2 + Vd
% Frekans ölçülünce V0, oradan da Vd bulunur.
A  = 2.0106e-4;                                            % [m^2] piston etkin alanı
BE = 1.6e9;                                                % [Pa]  yağın hacim modülü
yariStrok = 0.09508;                                       % [m]   L/2
ornekleme = 1000;                                          % [Hz]
Nfft      = 4096;                                          % FFT boyu (sıfır eklenerek ince frekans ekseni)

TR = egitim_kayitlari(1);
frekans = zeros(1,4);                                      % [Hz] her basamağın salınım frekansı

for j = 1:4
    D = TR{10+j};                                          % 11-14: 40 mm basamaklar

    % Basamaktan yaklaşık 40-100 ms sonraki yük kuvveti (basamak 0,321 s'de)
    w = D.t > 0.36 & D.t < 0.42;
    y = detrend(D.F(w));                                   % ortalama ve eğim çıkarılır

    % 60-160 Hz arasında spektrumun tepesi
    genlik = abs(fft(y.*hann(numel(y)), Nfft));
    fEksen = (0:Nfft-1)'*ornekleme/Nfft;                   % [Hz]
    genlik(fEksen <= 60 | fEksen >= 160) = 0;
    [~, tepe]  = max(genlik);
    frekans(j) = fEksen(tepe);
end

M  = p(par_no('M'));
V0 = 2*BE*A^2/(M*(2*pi*median(frekans))^2);                % [m^3] orta konumda oda hacmi
Vd = V0 - A*yariStrok;                                     % [m^3] ölü hacim
p(par_no('Vd')) = Vd;
fprintf('Salınım frekansı %s Hz -> Vd = %.1f cm^3\n', mat2str(round(frekans)), 1e6*Vd);

%% 3) ÖLÇÜLMEYENLER: büyüklük mertebesi
p(par_no('zv')) = 1;                                       % [-] valf sönüm oranı: KABUL, aranmaz (veri onu
                                                           %     frekans ve ölü zamandan ayıramıyor)
p(par_no('CT')) = 5e-13;                                   % [m^3/(s Pa)] piston sızıntısı
p(par_no('wv')) = 1400;                                    % [rad/s] valf frekansı (p2 üç ayrı değerle başlar)
p(par_no('Td')) = 1e-3;                                    % [s]     ölü zaman    (p2 üç ayrı değerle başlar)

%% 4) ÇİZELGE VE KAYIT
T = par_adlari;
T.baslangic = p';
disp(T(:, {'ad','baslangic','birim','anlam'}));

p_baslangic = p;
save(fullfile(Y.sonuc,'plant_baslangic.mat'), 'p_baslangic');   % p2 bunu okur

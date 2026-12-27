% V0_HAM_VERIYI_CEVIR  Ham test dosyalarını SI birimine çevirir ve .mat olarak yazar.
%
% NEDEN GEREKLİ?
%   Ham dosyalarda konum mm, basınç bar, debi L/dk birimindedir ve sütun adları
%   dosyadan dosyaya değişir. Öbür betikler tek biçimde (SI) kayıt bekler.
%   Bir kez çalıştırmak yeterlidir; çevrilmiş kayıtlar depoda hazırdır.
%
% ADIMLAR
%   1) Sürekli kayıtlar (üçgen, sinüs, tarama...) dosya dosya çevrilir
%   2) Basamak kaydı kesilir: her basamak ayrı dosya olur
%
% YENİ TEST EKLEMEK İÇİN: aşağıdaki "testler" listesine bir satır ekleyin.
%
% Girdi : veri/ham/*.txt
% Çıktı : veri/kayitlar/*.mat (her dosyada D yapısı; alanları ham_oku fonksiyonunda)

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% 1) SÜREKLİ KAYITLAR
% Kp ve Ki, 4_nihai/n1_kontrolcu_tanimlama.m ile kayıtların kendisinden bulunmuştur.
testler = {
%    yeni ad                ham dosya                               Kp [%/m]  Ki [%/(m s)]
    'ucgen_10mmps',        'surtunme/Tri_10mmPs_NoAcc.txt',         5000,     45000   % üçgen, 10 mm/s sabit hız
    'ucgen_20mmps',        'surtunme/Tri_20mmPs_NoAcc.txt',         5000,     45000   % üçgen, 20 mm/s
    'ucgen_30mmps',        'surtunme/Tri_30mmPs_Acc.txt',           5000,     45000   % üçgen, 30 mm/s
    'ucgen_40mmps',        'surtunme/Tri_40mmPs_NoAcc.txt',         5000,     45000   % üçgen, 40 mm/s
    'ucgen_50mmps',        'surtunme/Tri_50mmPs_NoAcc.txt',         5000,     45000   % üçgen, 50 mm/s
    'ucgen_60mmps_1',      'surtunme/Tri_60mmPs_Acc.txt',           5000,     45000   % üçgen, 60 mm/s, birinci test
    'ucgen_60mmps_2',      'surtunme/Tri_60mmPs_Acc_2.txt',         5000,     45000   % üçgen, 60 mm/s, ikinci test
    'sinus_0p2Hz',         'surtunme/Sine_0.2Hz_80mm_NoAcc.txt',    5000,     45000   % sinüs, 0,2 Hz
    'sinus_0p5Hz',         'surtunme/Sine_0.5Hz_30mm_Acc.txt',      5000,     45000   % sinüs, 0,5 Hz
    'sinus_1Hz',           'surtunme/Sine_1Hz_30mm_Acc.txt',        5000,     45000   % sinüs, 1 Hz
    'sinus_1p5Hz',         'surtunme/Sine_1.5Hz_30mm_Acc.txt',      5000,     45000   % sinüs, 1,5 Hz
    'sinus_2Hz',           'surtunme/Sine_2Hz_30mm_Acc.txt',        5000,     45000   % sinüs, 2 Hz
    'basamak_PI_10mm_tam', 'surtunme/Step_10mm_NoAcc.txt',          5000,     40000   % 10 mm basamak, PI, kaydın tamamı
    'tarama_R0',           '20260107_tarama_R0.txt',                5000,     45000   % frekans taraması, 30 mm genlik
    'genisbant_BB',        '20260326_genisbant_BB.txt',             5000,     40000   % geniş bantlı hareket
    'acik_cevrim_100',     '20251211_acik_cevrim_100.txt',          0,        0       % açık çevrim, +-%100 komut (denetleyici yok)
    };

for i = 1:size(testler,1)
    D = ham_oku(fullfile(Y.ham, testler{i,2}));            % oku ve SI birimine çevir

    D.ad     = testler{i,1};                               % kaydın adı
    D.kaynak = testler{i,2};                               % geldiği ham dosya
    D.Kp     = testler{i,3};                               % [%/m]     testteki oransal kazanç
    D.Ki     = testler{i,4};                               % [%/(m s)] testteki integral kazancı
    D.tur    = 'surekli';                                  % kayıt türü

    save(fullfile(Y.kayit, [D.ad '.mat']), 'D');
    fprintf('%-22s %7.1f s  <- %s\n', D.ad, D.t(end), D.kaynak);
end

%% 2) BASAMAKLAR
once  = 0.02;                                              % [s] kesit basamaktan bu kadar önce başlar
sonra = 0.9;                                               % [s] ve bu kadar sonra biter
atlamaEsigi = 5e-3;                                        % [m] referans bir örnekte bundan çok değişirse basamaktır

% 2a) 12 basamaklı uzun kayıt (yalnız oransal denetim, Ki = 0)
D = ham_oku(fullfile(Y.ham, '20250916_basamaklar_P.txt'));
D.Kp = 5400;
D.Ki = 0;
D.kaynak = '20250916_basamaklar_P.txt';

basamakAnlari = find(abs(diff(D.r)) > atlamaEsigi);        % basamaktan hemen önceki örneklerin numarası

for i = 1:numel(basamakAnlari)
    n = basamakAnlari(i);
    yukseklik = round(1e3*(D.r(n+1) - D.r(n)));            % [mm] işaretli basamak yüksekliği

    if yukseklik < 0
        yon = 'eksi';
    else
        yon = 'arti';
    end

    ad = sprintf('basamak_P_%02d_%s_%dmm', i, yon, abs(yukseklik));
    kesip_kaydet(D, D.t(n)-once, D.t(n)+sonra, ad, Y);
end

% 2b) PI denetimli 10 mm basamak (yukarıda çevrilen kayıttan kesilir)
yuklenen = load(fullfile(Y.kayit, 'basamak_PI_10mm_tam.mat'));
D = yuklenen.D;
n = find(abs(diff(D.r)) > atlamaEsigi & D.t(1:end-1) < 30, 1);   % ilk 30 s içindeki ilk basamak
kesip_kaydet(D, D.t(n)-once, D.t(n)+sonra, 'basamak_PI_10mm', Y);

%% YARDIMCI FONKSİYONLAR

function kesip_kaydet(D, basla, bitir, ad, Y)
% Kaydın basla..bitir [s] aralığını ayrı bir dosyaya yazar.
ornekSayisi = numel(D.t);
aralik      = D.t >= basla & D.t < bitir;

% Boyu zaman vektörüyle aynı olan her alan bir sinyaldir; hepsi kesilir.
alanlar = fieldnames(D);
for i = 1:numel(alanlar)
    if numel(D.(alanlar{i})) == ornekSayisi
        D.(alanlar{i}) = D.(alanlar{i})(aralik);
    end
end

D.t      = D.t - D.t(1);                                   % zaman sıfırdan başlasın
D.ad     = ad;
D.tur    = 'basamak';
D.aralik = [basla bitir];                                  % [s] uzun kayıttaki yeri

save(fullfile(Y.kayit, [ad '.mat']), 'D');
fprintf('%-28s %.2f s\n', ad, D.t(end));
end


function D = ham_oku(dosya)
% RMC200 .txt dosyasını okur. Sütunlar sıraya göre değil ADINA göre bulunur.

% İlk satır: sütun adları (sekmeyle ayrılmış, tırnak içinde)
fid = fopen(dosya, 'r');
ilkSatir = fgetl(fid);
fclose(fid);
basliklar = strrep(strsplit(ilkSatir, sprintf('\t')), '"', '');

% Kalan satırlar: sayılar
M = readmatrix(dosya, 'FileType','text', 'NumHeaderLines',1, 'Delimiter','\t');

% Sütun numaraları. İki ad varsa dosyalar arasında ad değişmiştir.
cZaman  = sutun_bul(basliklar, 'Time');
cKonum  = sutun_bul(basliklar, 'xc_mm Actual Position', 'ramPos_mm Actual Position');
cA      = sutun_bul(basliklar, 'P_A_bar', 'chamberA_bar');
cB      = sutun_bul(basliklar, 'P_B_bar', 'chamberB_bar');
cBesle  = sutun_bul(basliklar, 'P_supply_bar', 'supplyPressure_bar');
cDonus  = sutun_bul(basliklar, 'P_return_bar', 'returnPresure_bar');   % ham dosyada "Presure" yazılmıştır
cDebi   = sutun_bul(basliklar, 'Q_return_lpm');
cSicak  = sutun_bul(basliklar, 'T_supply_deg', 'supplyTemperature_deg');

% Zamanı, konumu ya da oda basıncı eksik olan satırları at
tamSatir = all(isfinite(M(:, [cZaman cKonum cA cB])), 2);
M = M(tamSatir, :);

D.t  = M(:, cZaman);
D.t  = D.t - D.t(1);                                       % [s]    zaman, sıfırdan başlar
D.r  = M(:, sutun_bul(basliklar,'Target Position')) * 1e-3;   % [m]   konum referansı
D.x  = M(:, cKonum) * 1e-3;                                % [m]    ölçülen konum
D.v  = M(:, sutun_bul(basliklar,'Actual Velocity')) * 1e-3;   % [m/s] denetleyicinin hesapladığı hız (100 Hz süzgeçli)
D.u  = M(:, sutun_bul(basliklar,'Control Output'));        % [%]    valf komutu; %100 = 25 mA
D.pA = M(:, cA) * 1e5;                                     % [Pa]   A odası basıncı
D.pB = M(:, cB) * 1e5;                                     % [Pa]   B odası basıncı
D.ps = M(:, cBesle) * 1e5;                                 % [Pa]   besleme basıncı
D.pr = M(:, cDonus) * 1e5;                                 % [Pa]   dönüş basıncı

if isempty(cDebi)
    D.qr = zeros(size(D.t));                               % 16.09.2025 kaydında debi yoktur, 0 yazılır
else
    D.qr = M(:, cDebi) / 60e3;                             % [m^3/s] dönüş debisi (L/dk -> m^3/s)
end

D.T = M(:, cSicak);                                        % [°C]   yağ sıcaklığı
end


function no = sutun_bul(basliklar, varargin)
% Verilen adları sırayla dener, ilk bulunanın sütun numarasını döndürür.
% Hiçbiri yoksa boş döner.
no = [];
for i = 1:numel(varargin)
    no = find(contains(basliklar, varargin{i}), 1);
    if ~isempty(no)
        return
    end
end
end

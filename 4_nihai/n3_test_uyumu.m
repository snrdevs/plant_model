% N3_TEST_UYUMU  Nihai plant + kontrolcü, 27 test kaydıyla karşılaştırılır (validation).
%
% BENZETİM ÖLÇÜMDEN NE ALIR?
%   Referans, besleme/dönüş basıncı, ilk durum ve valfin sıfır kayması
%   (u_bias: kayıt başına tek sabit, kaydın kendisinden hesaplanır).
%   Konumu, hızı, oda basınçlarını ve komutu kendisi hesaplar.
%
% ADIMLAR
%   1) 27 testin benzetimi ve farklar
%   2) Çizelge ve grup özetleri
%   3) Grafik: dört ayrılmış test
%
% Çıktı : sonuclar/test_uyumu_<kaynak>.csv ve test_uyumu_<kaynak>.png

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% SEÇİM
kaynak = 'referans';                                       % 'referans': makaledeki, 'yeni': p2'de sizin bulduğunuz

p = nihai_parametreler(kaynak);
[testAdlari, rol] = test_listesi;
testSayisi = numel(testAdlari);
barBasinaN = 20.106;                                       % [N/bar] A*1e5: kuvvet farkını bara çevirir

%% 1) BENZETİM VE FARKLAR
% Uyum ölçütü [%]: 100 = kusursuz, 0 = ölçümün ortalaması kadar iyi
uyum = @(olcum,model) 100*(1 - norm(olcum-model)/norm(olcum-mean(olcum)));

sonuclar = zeros(testSayisi, 8);
for j = 1:testSayisi
    D = kayit_al(testAdlari{j}, 310);                      % 310 s: en uzun kaydın da tamamı
    R = eksen_kos(D, p);

    w = R.w;                                               % değerlendirilen örnekler
    if strcmp(testAdlari{j}, 'tarama_R0')
        w = w & D.t >= 160;                                % taramanın yalnız ayrılmış iniş yarısı
    end

    hataOlcum = D.r - D.x;                                 % [m] ölçülen izleme hatası
    hataModel = D.r - R.x;                                 % [m] benzetimdeki izleme hatası

    sonuclar(j,1) = 1e6*rms(hataOlcum(w));                 % [um]
    sonuclar(j,2) = 1e6*rms(hataModel(w));                 % [um]
    sonuclar(j,3) = 1e6*rms(R.x(w)-D.x(w));                % [um]   konum farkı
    sonuclar(j,4) = uyum(hataOlcum(w), hataModel(w));      % [%]
    sonuclar(j,5) = 1e3*rms(R.v(w)-D.v(w));                % [mm/s] hız farkı
    sonuclar(j,6) = uyum(D.v(w), R.v(w));                  % [%]
    sonuclar(j,7) = rms(R.F(w)-D.F(w))/barBasinaN;         % [bar]  yük basıncı farkı
    sonuclar(j,8) = uyum(D.F(w), R.F(w));                  % [%]
end

%% 2) ÇİZELGE VE GRUP ÖZETLERİ
T = array2table(round(sonuclar,2), 'VariableNames', ...
    {'izleme_olcum_um','izleme_model_um','konum_farki_um','izleme_uyumu', ...
     'hiz_farki_mmps','hiz_uyumu','pL_farki_bar','pL_uyumu'});
T = [table(testAdlari', rol', 'VariableNames',{'test','rol'}), T];
disp(T);
writetable(T, fullfile(Y.sonuc, ['test_uyumu_' kaynak '.csv']));

% Her satır: grup adı, testlerin sıra numaraları (test_listesi.m)
gruplar = {
    'sinüs/üçgen eğitim',            1:7
    'sinüs/üçgen ayrılmış',          8:12
    '40 mm basamak (eğitim)',        15:18
    '80-160 mm basamak (ayrılmış)',  19:26
    };
for i = 1:size(gruplar,1)
    ortanca = median(sonuclar(gruplar{i,2}, [3 5 7]), 1);  % konum, hız, basınç farkı
    fprintf('%-30s ortanca: %.0f um, %.2f mm/s, %.2f bar\n', gruplar{i,1}, ortanca);
end

%% 3) GRAFİK: dört ayrılmış test (sütun: test, satır: sinyal)
cizilenler = {
%    test                       çizilen aralık [s]
    'sinus_1Hz',                [1 2.5]
    'genisbant_BB',             [20 41.5]
    'basamak_PI_10mm',          [.315 .415]
    'basamak_P_10_arti_160mm',  [.315 .535]
    };

sekil = figure('Color','w', 'Position',[50 50 1300 800]);
tiledlayout(4, 4, 'TileIndexing','columnmajor', 'TileSpacing','compact');

for j = 1:size(cizilenler,1)
    ad     = cizilenler{j,1};
    aralik = cizilenler{j,2};

    D = kayit_al(ad, 50);
    R = eksen_kos(D, p);
    w = D.t > aralik(1) & D.t < aralik(2);
    t = D.t(w);

    % Konum
    nexttile;
    plot(t, 1e3*D.x(w), 'k', t, 1e3*R.x(w), 'b', 'LineWidth',1.1);
    grid on; axis tight;
    title(ad, 'Interpreter','none');
    ylabel('x (mm)');
    if j == 1
        legend('ölçüm', 'model');
    end

    % Konum farkı
    nexttile;
    plot(t, 1e6*(R.x(w)-D.x(w)), 'b');
    grid on; axis tight;
    ylabel('fark (\mum)');

    % Hız
    nexttile;
    plot(t, 1e3*D.v(w), 'k', t, 1e3*R.v(w), 'b', 'LineWidth',1.1);
    grid on; axis tight;
    ylabel('v (mm/s)');

    % Yük basıncı
    nexttile;
    plot(t, D.F(w)/barBasinaN, 'k', t, R.F(w)/barBasinaN, 'b', 'LineWidth',1.1);
    grid on; axis tight;
    ylabel('P_L (bar)');
    xlabel('t (s)');
end

exportgraphics(sekil, fullfile(Y.sonuc, ['test_uyumu_' kaynak '.png']), 'Resolution',130);

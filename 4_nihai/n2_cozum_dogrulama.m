% N2_COZUM_DOGRULAMA  Denklemler doğru çözülüyor mu? (verification)
%
% Deneyle ilgisi yoktur; yalnız hesabın kendisi sınanır:
%   1) MATLAB benzetimi ile Simulink modeli aynı sonucu veriyor mu?
%   2) Plant adımı yarıya inince (0,1 -> 0,05 ms) sonuç değişiyor mu?
%      Değişmiyorsa adım yeterince küçüktür.
%
% Girdi : nihai parametreler ve 27 test kaydı
% Çıktı : sonuclar/cozum_dogrulama.csv
% Süre  : ilk koşuda model derlenir, toplam birkaç dakika

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% SEÇİMLER
kaynak = 'referans';                                       % 'referans': makaledeki, 'yeni': p2'nin sonucu
sure   = 10;                                               % [s] uzun kayıtların koşulan bölümü
                                                           %     (30 yazılırsa tezdeki çizelge)

p = nihai_parametreler(kaynak);
testAdlari = test_listesi;
testSayisi = numel(testAdlari);
model = 'plantModel_nihai';
barBasinaN = 20.106;                                       % [N/bar] A*1e5: kuvvet farkını bara çevirir

%% 1) SIMULINK MODELİNİ BELLEĞE AL (dosya değişmez)
araKlasor = fullfile(tempdir, 'plant_tanimlama_slcache');  % Simulink'in ara dosyaları
if ~exist(araKlasor, 'dir')
    mkdir(araKlasor);
end
Simulink.fileGenControl('set', 'CacheFolder',araKlasor, 'CodeGenFolder',araKlasor);
load_system(model);

%% 2) HER TESTİ ÜÇ KEZ KOŞ
% Sütunlar: Simulink konum [um], basınç [bar]; yarım adım konum [um], basınç [bar]
farklar = zeros(testSayisi, 4);

for j = 1:testSayisi
    D = kayit_al(testAdlari{j}, sure);

    % MATLAB: normal adım ve yarım adım
    R      = eksen_kos(D, p);                              % 0,1 ms
    Ryarim = eksen_kos(D, p, 20);                          % 0,05 ms
    w = R.w;                                               % değerlendirilen örnekler

    % Simulink: değişkenler workspace'e yazılmadan modele aktarılır
    V = simulink_degiskenleri(D, p);
    girdi = Simulink.SimulationInput(model);
    % Modelin "önce n5'i çalıştırın" denetimi burada gereksizdir, kapatılır
    girdi = girdi.setModelParameter('InitFcn', '');
    degiskenAdlari = fieldnames(V);
    for i = 1:numel(degiskenAdlari)
        girdi = girdi.setVariable(degiskenAdlari{i}, V.(degiskenAdlari{i}));
    end
    S = simulink_oku(sim(girdi), D);

    farklar(j,1) = 1e6*rms(S.x(w)-R.x(w));
    farklar(j,2) = rms(S.F(w)-R.F(w))/barBasinaN;
    farklar(j,3) = 1e6*rms(Ryarim.x(w)-R.x(w));
    farklar(j,4) = rms(Ryarim.F(w)-R.F(w))/barBasinaN;

    fprintf('%-26s Simulink %.2f um %.3f bar | yarım adım %.2f um %.3f bar\n', ...
            testAdlari{j}, farklar(j,:));
end

%% 3) ÇİZELGE
T = array2table(round(farklar,3), 'RowNames',testAdlari, 'VariableNames', ...
    {'simulink_x_um','simulink_pL_bar','yarimadim_x_um','yarimadim_pL_bar'});
writetable(T, fullfile(Y.sonuc,'cozum_dogrulama.csv'), 'WriteRowNames',true);

surekliTestler = 1:14;
basamaklar     = 15:27;
fprintf('En büyük: sürekli testler %s | basamaklar %s\n', ...
        mat2str(max(farklar(surekliTestler,:)),3), mat2str(max(farklar(basamaklar,:)),3));

% N1_KONTROLCU_TANIMLAMA  Denetleyicinin (RMC200) denklemini ve kazançlarını bulur.
%
% NEDEN GEREKLİ?
%   Kapalı çevrim benzetimi, testteki kontrolcünün aynısını ister. Bu betik iki şeyi
%   kayıtların kendisinden gösterir:
%     1) Kontrolcü bir PI'dır; Kp ve Ki kaçtır?
%     2) Kaydedilen hız nasıl hesaplanmıştır? (konum farkı + 100 Hz süzgeç)
%
% Plant modeli kullanılmaz; betiği istediğiniz zaman çalıştırabilirsiniz.
% Bulunan Kp ve Ki, veri/v0_ham_veriyi_cevir.m içindeki listede yazılıdır.
%
% Girdi : veri/kayitlar
% Çıktı : sonuclar/kontrolcu.csv

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları
Ts = 1e-3;                                                 % [s] denetleyici adımı

%% 1) KAZANÇLAR
% PI yasası:  u(k) = Kp*e(k) + Ki*Ts*(e(1)+...+e(k)) + sabit
% Komut doymadığı sürece bu, üç bilinmeyenli doğrusal bir denklemdir.
% Her örnek bir denklem verir; Kp, Ki ve sabit en küçük karelerle bulunur.
doymaSiniri = 99.5;                                        % [%] bunun üstünde komut doymuş sayılır
enCokOrnek  = 20000;                                       % en çok 20 s'lik bölüm kullanılır

dosyalar = dir(fullfile(Y.kayit,'*.mat'));
satirlar = {};

for j = 1:numel(dosyalar)
    [~, ad] = fileparts(dosyalar(j).name);
    if strcmp(ad, 'acik_cevrim_100')
        continue                                           % açık çevrim kaydında denetleyici yok
    end

    yuklenen = load(fullfile(Y.kayit, dosyalar(j).name));
    D = yuklenen.D;
    e = D.r - D.x;                                         % [m] izleme hatası

    % Son doyma anından sonrası kullanılır (doymada integratör farklı davranabilir)
    sonDoyma = find(abs(D.u) > doymaSiniri, 1, 'last');
    if isempty(sonDoyma)
        sonDoyma = 0;
    end
    w = (sonDoyma+5 : min(numel(e), sonDoyma+enCokOrnek))';

    % Doğrusal uydurma: komut = terimler * katsayilar
    terimler   = [e(w), Ts*cumsum(e(w)), ones(numel(w),1)];
    katsayilar = terimler \ D.u(w);
    Kp = katsayilar(1);                                    % [%/m]
    Ki = katsayilar(2);                                    % [%/(m s)]
    kalanFark = rms(D.u(w) - terimler*katsayilar);         % [%] sıfıra yakınsa yasa doğrudur

    satirlar(end+1,:) = {ad, Kp, Ki, kalanFark, D.Kp, D.Ki}; %#ok<SAGROW>
end

T = cell2table(satirlar, 'VariableNames', ...
    {'kayit','Kp_bulunan','Ki_bulunan','kalan_fark_yuzde','Kp_kullanilan','Ki_kullanilan'});
disp(T);
writetable(T, fullfile(Y.sonuc,'kontrolcu.csv'));

%% 2) HIZ KANALI
% Sav: kaydedilen hız = konum farkı/Ts, 4. derece 100 Hz Butterworth süzgecinden geçmiş.
% Aynı hesap burada yinelenir ve kayıtla karşılaştırılır.
[pay, payda] = butter(4, 100/500);
ornekKayitlar = {'sinus_2Hz', 'basamak_PI_10mm', 'ucgen_50mmps'};   % üç farklı hareket

for j = 1:numel(ornekKayitlar)
    yuklenen = load(fullfile(Y.kayit, [ornekKayitlar{j} '.mat']));
    D = yuklenen.D;

    hizHesap = filter(pay, payda, [0; diff(D.x)]/Ts);      % [m/s]
    w = 60:numel(hizHesap);                                % süzgecin başlangıç etkisi atılır

    fprintf('%-18s hız kanalı farkı %.4f mm/s (hızın RMS değeri %.1f mm/s)\n', ...
            ornekKayitlar{j}, 1e3*rms(hizHesap(w)-D.v(w)), 1e3*rms(D.v(w)));
end

% Basınç kanalının 0,5 ms gecikmesi 2_surtunme betiklerinde bulunur (tp).

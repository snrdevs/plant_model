function S = surtunme_verisi()
% SURTUNME_VERISI  27 kaydı sürtünme tanımlaması için hazırlar.
%
% Çıktı S: yapı dizisi, her eleman bir kayıt
%   S(j).ad           kayıt adı
%   S(j).v  [m/s]     hız
%   S(j).F  [N]       hidrolik kuvvet A*(pA-pB)
%   S(j).a  [m/s^2]   ivme
%   S(j).j  [m/s^3]   ivmenin türevi (basınç gecikmesini düzeltmek için)
%   S(j).m            değerlendirilen örnekler (true/false)
%   S(j).sg [N]       bu kayıtta "bir birim" sayılan kuvvet hatası
%   S(j).egitim       tanımlamada kullanılıyor mu (true), sınama için mi ayrıldı (false)
%
% Sıra numaraları:
%    1-7   eğitim: yavaş/orta hızlı üçgen ve sinüsler
%    8-12  ayrılmış üçgen ve sinüsler
%   13     frekans taraması          (eğitim)
%   14     açık çevrim               (eğitim)
%   15     10 mm basamak             (ayrılmış)
%   16-19  40 mm basamaklar          (eğitim)
%   20-27  80 ve 160 mm basamaklar   (ayrılmış)

%% 1) KAYIT LİSTESİ
egitimAdlari   = {'ucgen_10mmps', 'ucgen_20mmps', 'ucgen_50mmps', 'ucgen_30mmps', ...
                  'sinus_0p2Hz', 'sinus_0p5Hz', 'sinus_1p5Hz'};
ayrilmisAdlari = {'ucgen_40mmps', 'ucgen_60mmps_1', 'ucgen_60mmps_2', 'sinus_1Hz', 'sinus_2Hz'};
ozelAdlar      = {'tarama_R0', 'acik_cevrim_100', 'basamak_PI_10mm_tam'};

TARAMA = 13;  ACIK_CEVRIM = 14;  BASAMAK_10MM = 15;        % özel kayıtların sıra numarası
egitimNo = [1:7, TARAMA, ACIK_CEVRIM, 16:19];

anaKlasor    = fileparts(fileparts(mfilename('fullpath')));
kayitKlasoru = fullfile(anaKlasor, 'veri', 'kayitlar');
dosyalar     = dir(fullfile(kayitKlasoru, 'basamak_P_*.mat'));
basamakAdlari = erase(sort({dosyalar.name}), '.mat');      % 12 büyük basamak, test sırasıyla

adlar = [egitimAdlari, ayrilmisAdlari, ozelAdlar, basamakAdlari];

%% 2) SÜZGEÇLER
% Bütün kuvvet terimleri aynı süzgeçten geçer; aralarında faz farkı oluşmaz.
Ts = 1e-3;                                                 % [s] kayıt aralığı
[bKuvvet, aKuvvet] = butter(2, 60/500);                    % 60 Hz: kuvvet ve ivme
[bHiz, aHiz]       = butter(2, 100/500);                   % 100 Hz: hız

%% 3) HER KAYDI HAZIRLA
S = struct([]);
for j = 1:numel(adlar)

    % 3a) Kaydı oku ve değerlendirilecek örnekleri (w) seç
    if j == ACIK_CEVRIM
        % Denetleyici olmadığı için kayit_al kullanılmaz, dosya doğrudan okunur
        yuklenen = load(fullfile(kayitKlasoru, [adlar{j} '.mat']));
        D   = yuklenen.D;
        D.F = 2.0106e-4*(D.pA - D.pB);                     % [N]
        w = abs(D.x) < 0.08 & D.t > 9.9 & abs(D.v) > 0.01; % strok sonlarından uzak, hareketli bölüm
    else
        if j == TARAMA
            enUzunSure = 160;                              % [s]
        else
            enUzunSure = 30;                               % [s]
        end
        D = kayit_al(adlar{j}, enUzunSure);
        t = D.t;

        if j == TARAMA                                     % yükseliş yarısından üç pencere
            w = (t > 66 & t < 72) | (t > 97 & t < 101) | (t > 138 & t < 141);
        elseif j == BASAMAK_10MM                           % basamak anı ve sonrası
            w = t > 0.52 & t < 1;
        elseif j > BASAMAK_10MM                            % büyük basamaklar
            w = t > 0.31 & t < 0.8;
        else                                               % sinüs ve üçgenler: uçlar atılır
            w = t > 0.3 & t < t(end)-0.05;
        end
    end

    % 3b) Hız, kuvvet, ivme (filtfilt gecikme eklemez)
    v = filtfilt(bHiz, aHiz, gradient(D.x, Ts));

    S(j).ad = adlar{j};
    S(j).v  = v;
    S(j).F  = filtfilt(bKuvvet, aKuvvet, D.F);
    S(j).a  = filtfilt(bKuvvet, aKuvvet, gradient(v, Ts));
    S(j).j  = gradient(S(j).a, Ts);

    % 3c) Değerlendirme maskesi
    S(j).m = w;
    if j == ACIK_CEVRIM
        S(j).m = S(j).m & abs(S(j).a) < 20;                % yalnız hızın az değiştiği bölümler
    end

    % 3d) Hata ölçeği: 3 N ile atalet kuvvetinin %5'inin bileşkesi
    yaklasikKutle = 4.4;                                   % [kg]
    S(j).sg = hypot(3, 0.05*yaklasikKutle*rms(S(j).a(S(j).m)));

    S(j).egitim = ismember(j, egitimNo);
end

S(ACIK_CEVRIM).sg = 9;                                     % [N] açık çevrim kaydının kendi saçılımı
end

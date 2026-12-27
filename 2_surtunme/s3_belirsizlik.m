% S3_BELIRSIZLIK  Hangi sürtünme parametresi ne kadar güvenilir?
%
% FİKİR
%   Eğitim kayıtları birer birer çıkarılır ve arama her seferinde yinelenir.
%   Bir kaydın çıkması bir parametreyi çok değiştiriyorsa, veri o parametreyi
%   iyi belirlemiyor demektir; değeri tek başına yorumlanmamalıdır.
%
% Girdi : sonuclar/surtunme.mat (s2)
% Çıktı : sonuclar/surtunme_belirsizlik.csv
% Süre  : 12 çekirdekte yaklaşık 5 dakika

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

s2  = load(fullfile(Y.sonuc,'surtunme.mat'));              % s2'nin sonucu
S   = surtunme_verisi();
egt = S([S.egitim]);                                       % 13 eğitim kaydı
kayitSayisi = numel(egt);

%% 1) ARAMA AYARLARI (filmli LuGre, s2 ile aynı)
i     = s2.serbest{3};                                     % aranan parametrelerin numaraları
p0    = s2.p_surtunme;                                     % başlangıç: s2'nin sonucu
olcek = s2.olcek(i);
alt   = s2.alt(i)./olcek;                                  % ölçekli sınırlar
ust   = s2.ust(i)./olcek;
ayar  = optimoptions('lsqnonlin', 'Display','off', ...
                     'MaxIterations',60, 'FiniteDifferenceStepSize',1e-3);

%% 2) KAYIT ÇIKARARAK YENİDEN ARA (paralel)
bulunan = zeros(kayitSayisi, numel(i));                    % satır: çıkarılan kayıt, sütun: parametre

parfor n = 1:kayitSayisi
    kalan = egt;
    kalan(n) = [];                                         % n numaralı kayıt dışarıda

    fark = @(y) toplam_fark(yerine_koy(p0, i, y.*olcek), kalan);
    y = lsqnonlin(fark, p0(i)./olcek, alt, ust, ayar);
    bulunan(n,:) = y.*olcek;
end

%% 3) ÇİZELGE
parametre    = s2.adlar(i)';
deger        = p0(i)';                                     % bütün kayıtlarla bulunan
en_kucuk     = min(bulunan)';
en_buyuk     = max(bulunan)';
aralik_yuzde = (100*(max(bulunan)-min(bulunan))./abs(p0(i)))';   % geniş aralık = zayıf belirlenmiş
T = table(parametre, deger, en_kucuk, en_buyuk, aralik_yuzde);
disp(T);
writetable(T, fullfile(Y.sonuc,'surtunme_belirsizlik.csv'));

%% YARDIMCI FONKSİYONLAR

function p = yerine_koy(p, i, y)
% Aranan değerleri p içindeki yerlerine koyar.
p(i) = y;
end


function r = toplam_fark(p, kayitlar)
% Bütün kayıtların ölçekli farkı (tek sütun), filmli LuGre yasasıyla.
filmliLuGre = 3;
r = cell(numel(kayitlar), 1);
for j = 1:numel(kayitlar)
    z = kayitlar(j);
    r{j} = surtunme_artik(p, filmliLuGre, z)/sqrt(nnz(z.m))/z.sg;
end
r = cell2mat(r);
end

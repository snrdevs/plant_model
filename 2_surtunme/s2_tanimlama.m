% S2_TANIMLAMA  Dört sürtünme yasasını aynı veriyle tanımlar ve karşılaştırır.
%
% NEDEN GEREKLİ?
%   Hangi sürtünme yasasının bu silindire uyduğu baştan bilinmez. Dördü de aynı
%   kayıtlarla ayarlanır; ayrılmış kayıtlardaki farklarına bakılarak biri seçilir.
%   Kütle M ve basınç gecikmesi tp de sürtünmeyle birlikte aranır.
%
% ADIMLAR
%   1) Aranan parametreler, ölçekler, sınırlar
%   2) Her yasa için beş ayrı başlangıç noktası
%   3) Arama (paralel)
%   4) Yasaların karşılaştırılması
%   5) Seçilen yasa, makaledeki değerlerle karşılaştırma, kayıt
%   6) Grafik
%
% Girdi : sonuclar/surtunme_ilk.mat (s1)
% Çıktı : sonuclar/surtunme.mat, surtunme_karsilastirma.csv, surtunme.png
% Süre  : 12 çekirdekte yaklaşık 1-3 dakika (Parallel Computing Toolbox ile)

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

S   = surtunme_verisi();                                   % bütün kayıtlar
egt = S([S.egitim]);                                       % yalnız eğitim kayıtları
ilk = load(fullfile(Y.sonuc,'surtunme_ilk.mat'));          % s1'in sonucu: p0 ve B

%% 1) ARANAN PARAMETRELER, ÖLÇEKLER VE SINIRLAR
% Birimler: kuvvet N, hız m/s, b N s/m, k0 N/m, süre s, M kg (bkz. par_adlari.m)
% Arama, her değeri kendi ölçeğine bölerek yapılır.
adlar = {'Fc+' 'Fc-' 'Fs+' 'Fs-' 'vs+' 'vs-' 'b+' 'b-' 'delta' 'k0' 'tup' 'tdn' 'M' 'beta' 'tp'};
olcek = [ 20    30    60    67   .01   .01   20   20   1       3e6  3e-3  .06   4   .3     .5e-3];
alt   = [  2     2    25    25   .001  .001   0    0   .3      2e5  1e-4  1e-3  2.5  0    -2e-3 ];
ust   = [ 60    60   110   110   .1    .1    90   90   2       2e7  .05   .5    6   .95    2e-3 ];

yasalar = {'statik Stribeck', 'LuGre', 'filmli LuGre', 'filmli elasto-plastik'};

% Her yasada hangi parametreler aranır? (yasada bulunmayanlar aranmaz)
serbest = {[1:9 13 15]                                     % statik: k0, film ve beta yok
           [1:10 13 15]                                    % LuGre: film ve beta yok
           [1:13 15]                                       % filmli LuGre: beta yok
           1:15}';                                         % elasto-plastik: hepsi

yasaSayisi = numel(yasalar);
parSayisi  = numel(adlar);

%% 2) BAŞLANGIÇ NOKTALARI
% Arama yerel bir çukura takılabilir. Bu yüzden her yasa birkaç ayrı noktadan başlar:
% ilki s1'in sonucu, öbürleri onun rastgele %35 oynatılmış halleri.
baslangicSayisi = 5;
oynatma = .35;
rng(2);                                                    % rastgele sayılar her koşuda aynı olsun

baslangiclar = cell(yasaSayisi, baslangicSayisi);
for k = 1:yasaSayisi
    for s = 1:baslangicSayisi
        p = min(ust, max(alt, ilk.p0));
        if s > 1
            p = p.*(1 + oynatma*randn(1,parSayisi));
            p = min(ust, max(alt, p));                     % sınırların içine çek
        end
        p(7:8) = max(p(7:8), 20);                          % viskoz sürtünme en az 20 N s/m'den başlasın
        if k == 1
            p(10) = 1e-3;                                  % statik yasada p(10) yumuşatma hızıdır [m/s]
        end
        baslangiclar{k,s} = p;
    end
end

%% 3) ARAMA (paralel)
aramaSayisi = yasaSayisi*baslangicSayisi;
SON = cell(1, aramaSayisi);                                % bulunan parametreler
J   = nan(1, aramaSayisi);                                 % bulunan maliyetler
ayar = optimoptions('lsqnonlin', 'Display','off', ...
                    'MaxIterations',60, 'FiniteDifferenceStepSize',1e-3);

parfor n = 1:aramaSayisi
    [k, s] = ind2sub([yasaSayisi baslangicSayisi], n);     % kaçıncı yasa, kaçıncı başlangıç
    p = baslangiclar{k,s};                                 %#ok<PFBNS>
    i = serbest{k};                                        %#ok<PFBNS> % aranan parametrelerin numaraları

    % Aranan (ölçekli) sayılar y -> 15 elemanlı p
    p_yap = @(y) yerine_koy(p, i, y.*olcek(i));            %#ok<PFBNS>
    fark  = @(y) toplam_fark(p_yap(y), k, egt);

    [y, J(n)] = lsqnonlin(fark, p(i)./olcek(i), ...
                          alt(i)./olcek(i), ust(i)./olcek(i), ayar);   %#ok<PFBNS>
    SON{n} = p_yap(y);
end

J   = reshape(J,   yasaSayisi, baslangicSayisi);           % satır: yasa, sütun: başlangıç
SON = reshape(SON, yasaSayisi, baslangicSayisi);

%% 4) YASALARIN KARŞILAŞTIRILMASI
P = cell(1, yasaSayisi);                                   % her yasanın en iyi parametreleri
E = zeros(yasaSayisi, numel(S));                           % [N] her kayıttaki RMS fark

for k = 1:yasaSayisi
    [~, enIyi] = min(J(k,:));
    P{k} = SON{k,enIyi};
    for j = 1:numel(S)
        r = surtunme_artik(P{k}, k, S(j));
        E(k,j) = rms(nonzeros(r));                         % sıfırlar değerlendirilmeyen örneklerdir
    end
end

% Kayıt numaraları surtunme_verisi.m'de
yasa                = yasalar';
maliyet_J           = min(J, [], 2);
egitim_N            = median(E(:,1:7), 2);
ayrilmis_N          = median(E(:,8:12), 2);
basamak_10mm_N      = E(:,15);
basamak_80_160mm_N  = median(E(:,20:27), 2);
T = table(yasa, maliyet_J, egitim_N, ayrilmis_N, basamak_10mm_N, basamak_80_160mm_N);
disp(T);
writetable(T, fullfile(Y.sonuc,'surtunme_karsilastirma.csv'));

% Farklı başlangıçlar aynı maliyete varıyorsa arama sağlamdır
disp('Her başlangıcın maliyeti (satır: yasa):');
disp(round(J,2));

%% 5) SEÇİLEN YASA VE KAYIT
secilen = 3;                                               % 3: filmli LuGre
p_surtunme = P{secilen};

% Makaledeki değerlerle yan yana
R = load(fullfile(Y.ref,'surtunme_v5.mat'));
fprintf('%-6s %12s %12s\n', '', 'bulunan', 'referans');
for i = 1:parSayisi
    fprintf('%-6s %12.4g %12.4g\n', adlar{i}, p_surtunme(i), R.P{3}(i));
end
fprintf('Referansın bu betikteki maliyeti: %.4f\n', sum(toplam_fark(R.P{3},3,egt).^2));

save(fullfile(Y.sonuc,'surtunme.mat'), 'p_surtunme', 'P', 'J', 'E', ...
     'adlar', 'yasalar', 'olcek', 'alt', 'ust', 'serbest');   % s3 ve p1 bunu okur

%% 6) GRAFİK
sekil = figure('Color','w', 'Position',[100 100 1000 360]);
tiledlayout(1, 2, 'TileSpacing','compact');

% Sol: kararlı kayma eğrisi. q = 1: +x yönü, q = 2: -x yönü
stribeck = @(q,v,p) p(q) + (p(q+2)-p(q))*exp(-(v/p(q+4)).^p(9)) + p(q+6)*v;
B = ilk.B;                                                 % s1'in ölçtüğü noktalar
hizEkseni = linspace(0, 1.4, 3000);                        % [m/s]

nexttile;
plot(1e3*B(:,1), B(:,2), 'ko');
hold on; grid on;
plot( 1e3*hizEkseni,  stribeck(1,hizEkseni,p_surtunme), 'b', ...
     -1e3*hizEkseni, -stribeck(2,hizEkseni,p_surtunme), 'b');
xlim([-250 250]); ylim([-60 60]);
xlabel('v (mm/s)'); ylabel('F_f (N)');
title('Kararlı kayma');
legend('ölçüm', 'model', 'Location','southeast');

% Sağ: 1 Hz sinüste yön değişimi (ayrılmış kayıt)
z  = S(11);
w  = 1765:1860;                                            % yön değişimi çevresindeki örnekler
t  = 0:numel(w)-1;                                         % [ms]
M  = p_surtunme(13);
tp = p_surtunme(15);
olculen = z.F(w) - M*(z.a(w) - tp*z.j(w));                 % [N] ölçülen sürtünme
[bSuz, aSuz] = butter(2, 60/500);                          % ölçümle aynı süzgeç

nexttile;
plot(t, olculen, 'k', 'LineWidth',1.5);
hold on; grid on;
for k = [1 3]                                              % statik ve filmli LuGre
    model = filtfilt(bSuz, aSuz, surtunme_kos(z.v, P{k}, k));
    plot(t, model(w));
end
xlabel('t (ms)'); ylabel('F_f (N)');
legend('ölçüm', 'statik', 'filmli LuGre');
title('Yön değişimi, 1 Hz sinüs (ayrılmış kayıt)');
exportgraphics(sekil, fullfile(Y.sonuc,'surtunme.png'), 'Resolution',150);

%% YARDIMCI FONKSİYONLAR

function p = yerine_koy(p, i, y)
% Aranan değerleri p içindeki yerlerine koyar.
p(i) = y;
end


function r = toplam_fark(p, yasa, kayitlar)
% Bütün kayıtların ölçekli farkı (tek sütun). Kayıtlar eşit ağırlıktadır.
r = cell(numel(kayitlar), 1);
for j = 1:numel(kayitlar)
    z = kayitlar(j);
    r{j} = surtunme_artik(p, yasa, z)/sqrt(nnz(z.m))/z.sg;
end
r = cell2mat(r);
end

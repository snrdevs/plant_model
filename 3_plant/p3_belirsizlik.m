% P3_BELIRSIZLIK  Valf ve yağ parametreleri ne kadar güvenilir?
%
% İKİ AYRI SORU
%   1) Kayıtlardan biri olmasaydı parametre ne kadar değişirdi?
%      Kayıtlar birer birer çıkarılıp arama yinelenir.
%   2) Parametreler birbirini telafi ediyor mu?
%      İki parametrenin etkisi benzerse veri onları ayıramaz: birinin hatası
%      öbürüyle kapatılır. İlişki katsayısı +-1'e yakınsa durum budur.
%
% Girdi : 'referans' ya da 'yeni' parametreler
% Çıktı : sonuclar/plant_belirsizlik.csv, plant_iliskiler.csv
% Süre  : birkaç dakika

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% SEÇİM
kaynak = 'yeni';                                           % 'yeni': p2'nin sonucu, 'referans': makaledeki değerler

p = nihai_parametreler(kaynak);
[id, olcek, alt, ust] = arama_ayari;
[TR, kayitAdlari] = egitim_kayitlari(5);                   % 5: p2'deki basamak ağırlığı
kayitSayisi = numel(TR);
n = numel(id);                                             % aranan parametre sayısı

%% 1) KAYIT ÇIKARARAK YENİDEN ARA
itmax = 8;                                                 % az yineleme: aralıklar gerçek belirsizlikten dar olabilir
bulunan = zeros(kayitSayisi, 34);

for c = 1:kayitSayisi
    kalan = TR([1:c-1, c+1:kayitSayisi]);                  % c numaralı kayıt dışarıda
    bulunan(c,:) = gauss_newton(p, id, olcek, alt, ust, kalan, itmax);
    fprintf('%2d/%d  %s çıkarıldı\n', c, kayitSayisi, kayitAdlari{c});
end

%% 2) PARAMETRELER BİRBİRİNİ TELAFİ EDİYOR MU?
% 2a) Türev matrisi: her parametre %0,5 oynatılır, artıkların değişimi ölçülür
r = artik_hesapla(p, TR);
J = zeros(numel(r), n);
oynatma = .005;

parfor c = 1:n
    z = p;
    z(id(c)) = z(id(c))*(1+oynatma);
    J(:,c) = (artik_hesapla(z,TR) - r)/oynatma;
end

% 2b) İlişki katsayıları ve duyarlılık
H  = J'*J;
C  = inv(H);                                               % kovaryans matrisi (orantılı)
s  = sqrt(diag(C));
iliskiler = C./(s*s');                                     % -1..+1 arası ilişki katsayıları
duyarlilik = sqrt(diag(H));                                % büyükse veri bu parametreye duyarlıdır

% 2c) Her parametrenin en güçlü ilişkisi (kendisi dışında)
[~, enGuclu] = max(abs(iliskiler - eye(n)), [], 2);
enGucluDeger = iliskiler(sub2ind([n n], (1:n)', enGuclu));

%% 3) ÇİZELGELER
sozluk = par_adlari;
T = sozluk(id, {'ad','birim'});
T.deger       = p(id)';
T.en_kucuk    = min(bulunan(:,id))';                       % 1. sorunun yanıtı
T.en_buyuk    = max(bulunan(:,id))';
T.duyarlilik  = duyarlilik;                                % 2. sorunun yanıtı
T.en_iliskili = T.ad(enGuclu);
T.iliski      = enGucluDeger;
disp(T);
writetable(T, fullfile(Y.sonuc,'plant_belirsizlik.csv'));

butunIliskiler = array2table(round(iliskiler,2), 'VariableNames',T.ad, 'RowNames',T.ad);
writetable(butunIliskiler, fullfile(Y.sonuc,'plant_iliskiler.csv'), 'WriteRowNames',true);

function Y = baslat()
% BASLAT  Klasör yollarını kurar.
%
% Bütün betikler ilk iş olarak bunu çağırır; elle çalıştırmanız gerekmez.
%
% Çıktı Y (klasör yolları):
%   Y.kok   : deponun ana klasörü
%   Y.ham   : ham test dosyaları (RMC200 .txt ve valf testi .mat)
%   Y.kayit : SI birimine çevrilmiş kayıtlar (.mat)
%   Y.sonuc : betiklerin yazdığı sonuçlar (her koşuda üzerine yazılır)
%   Y.ref   : makalede ve tezde kullanılan dondurulmuş değerler (betikler buraya yazmaz)

Y.kok   = fileparts(mfilename('fullpath'));
Y.ham   = fullfile(Y.kok, 'veri', 'ham');
Y.kayit = fullfile(Y.kok, 'veri', 'kayitlar');
Y.sonuc = fullfile(Y.kok, 'sonuclar');
Y.ref   = fullfile(Y.kok, 'sonuclar', 'referans');

% Kod klasörlerini MATLAB yoluna ekle
kodKlasorleri = {'ortak', '1_valf', '2_surtunme', '3_plant', '4_nihai'};
for i = 1:numel(kodKlasorleri)
    addpath(fullfile(Y.kok, kodKlasorleri{i}));
end
end

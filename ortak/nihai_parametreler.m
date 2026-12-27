function p = nihai_parametreler(kaynak)
% NIHAI_PARAMETRELER  34 plant parametresini yükler (sözlük: par_adlari.m).
%
%   'referans' : makalede ve tezde kullanılan dondurulmuş değerler (sonuclar/referans/P_v5.mat)
%   'yeni'     : sizin 3_plant/p2 koşunuzun sonucu (sonuclar/plant.mat)

Y = baslat;

switch kaynak
    case 'referans'
        yuklenen = load(fullfile(Y.ref, 'P_v5.mat'));
        p = yuklenen.p5;
    case 'yeni'
        yuklenen = load(fullfile(Y.sonuc, 'plant.mat'));
        p = yuklenen.p_plant;
    otherwise
        error('kaynak ''referans'' ya da ''yeni'' olmalı');
end
end

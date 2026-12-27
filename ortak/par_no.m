function i = par_no(ad)
% PAR_NO  Parametre adından p vektöründeki sıra numarasını bulur.
%
%   p(par_no('Vd')) = 5e-5;        tek ad
%   p(par_no({'K','k'}))           birden çok ad

sozluk = par_adlari;
ad = cellstr(ad);                                          % tek ad da hücre dizisi olsun

[bulundu, i] = ismember(ad, sozluk.ad);

if ~all(bulundu)
    error('Bilinmeyen parametre: %s', strjoin(ad(~bulundu), ', '));
end
end

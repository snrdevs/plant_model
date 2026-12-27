function [id, olcek, alt, ust] = arama_ayari()
% ARAMA_AYARI  Kapalı çevrim aramasının ayarları: hangi parametreler, hangi sınırlar.
%
% Aranacak parametreyi değiştirmek için "liste"ye satır ekleyin ya da satır silin.
% Birimler: par_adlari.m
%
% Çıktı : id              aranan parametrelerin p vektöründeki sıra numaraları
%         olcek,alt,ust   34 elemanlı ölçek, alt sınır, üst sınır
%                         (ölçek: parametrenin tipik büyüklüğü; arama buna bölerek yapılır)

liste = {
%    ad       ölçek      alt sınır  üst sınır
    'K',      3.34e-6,   2.4e-6,    4.4e-6      % valf debi kazancı
    'x0S',    0.5e-3,    0.02e-3,   2e-3        % besleme kenarı kaçağı
    'x0R',    0.5e-3,    0.02e-3,   2e-3        % dönüş kenarı kaçağı
    'k',      1,         0,         200         % kaçağın azalma katsayısı
    'wv',     1445,      300,       6000        % valf frekansı
    'Td',     1e-3,      0,         5.5e-3      % ölü zaman
    'i1',     6e-3,      2e-3,      2e-2        % negatif sapmanın akımı
    'g0',     0.3,       0,         1.5         % sıfırdaki bağıl kazanç
    'ic',     1e-3,      1e-4,      5e-3        % sıfır bölgesinin genişliği
    'n',      1,         0.4,       4           % geçişin üssü
    'Vd',     6e-5,      5e-6,      1.6e-4      % ölü hacim
    'CT',     1e-12,     0,         5e-12       % piston sızıntısı
    'a1',     5e-4,      0,         1.5e-3      % negatif sapma
    'w1',     1e-4,      3e-5,      1.5e-3      % negatif geçiş genişliği
    'a2',     5e-4,      -2e-3,     2e-3        % pozitif sapma
    'i2',     7e-3,      3e-3,      1.4e-2      % pozitif sapmanın akımı
    'w2',     2e-3,      4e-4,      5e-3        % pozitif geçiş genişliği
    };

id = par_no(liste(:,1))';

% Aranmayan parametreler için etkisiz değerler
parSayisi = 34;
olcek = ones(1, parSayisi);
alt   = -inf(1, parSayisi);
ust   = inf(1, parSayisi);

% Arananların değerlerini yerlerine koy
olcek(id) = [liste{:,2}];
alt(id)   = [liste{:,3}];
ust(id)   = [liste{:,4}];
end

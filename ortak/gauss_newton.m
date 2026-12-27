function [y, f] = gauss_newton(p, id, olcek, alt, ust, TR, itmax)
% GAUSS_NEWTON  Sınırlı, sönümlü Gauss-Newton araması.
%
% J(p) = r'*r değerini küçülten parametreleri bulur (r: artik_hesapla çıktısı).
%
% FİKİR
%   Her yinelemede iki iş yapılır:
%   1) Her parametre biraz oynatılır; artıkların nasıl değiştiği ölçülür (türev matrisi)
%   2) Bu türevlerden bir adım hesaplanır. Adımın boyunu "sönüm" ayarlar:
%      büyük sönüm = küçük ve güvenli adım. 12 ayrı sönüm denenir, en iyisi alınır.
%
% Girdi : p      başlangıç (34 eleman)
%         id     aranan parametrelerin sıra numaraları
%         olcek, alt, ust   ölçek ve sınırlar (34 eleman; arama_ayari.m)
%         TR     eğitim kayıtları
%         itmax  en çok yineleme
% Çıktı : y      en iyi parametreler (34 eleman)
%         f      maliyeti

%% BAŞLANGIÇ
id = id(:)';
n  = numel(id);                                            % aranan parametre sayısı
y  = p;                                                    % şimdiki en iyi parametreler
r  = artik_hesapla(y, TR);
f  = r'*r;                                                 % şimdiki maliyet

sonum      = 1e-2;                                         % başlangıç sönümü
turevAdimi = 2e-3;                                         % türev için bağıl oynatma
enAzKazanc = 2e-4;                                         % maliyet %0,02'den az düşerse arama biter
enCokSonum = 1e4;                                          % sönüm bunu aşarsa arama biter

for it = 1:itmax

    %% 1) TÜREV MATRİSİ (paralel): J(:,c) = c. parametrenin artıklara etkisi
    J = zeros(numel(r), n);
    parfor c = 1:n
        i = id(c);                                         % parametrenin p içindeki yeri
        oynatma = turevAdimi*max(1, abs(y(i)/olcek(i)))*olcek(i);         %#ok<PFBNS>
        if y(i)+oynatma > ust(i)                           %#ok<PFBNS>
            oynatma = -oynatma;                            % üst sınır aşılacaksa öbür yöne oynat
        end

        z = y;
        z(i) = z(i) + oynatma;
        J(:,c) = (artik_hesapla(z,TR) - r) / (oynatma/olcek(i));
    end

    H = J'*J;                                              % eğrilik (yaklaşık)
    g = J'*r;                                              % eğim

    %% 2) FARKLI SÖNÜMLERLE ADIM DENE (paralel)
    sonumler   = sonum*10.^(-2:.5:3.5);                    % 12 aday
    maliyetler = inf(size(sonumler));
    adaylar    = cell(size(sonumler));

    parfor c = 1:numel(sonumler)
        z = adim_at(y, id, H, g, sonumler(c), olcek, alt, ust);
        artik = artik_hesapla(z, TR);
        maliyetler(c) = artik'*artik;
        adaylar{c} = z;
    end

    [yeniMaliyet, c] = min(maliyetler);

    %% 3) KABUL YA DA RET
    if ~(yeniMaliyet < f)                                  % hiçbir adım iyileştirmedi
        sonum = sonum*30;                                  % daha küçük adımlarla yeniden dene
        if sonum > enCokSonum
            break
        end
        continue
    end

    kazanc = (f-yeniMaliyet)/f;                            % bağıl iyileşme
    y = adaylar{c};
    f = yeniMaliyet;
    r = artik_hesapla(y, TR);
    sonum = max(1e-6, sonumler(c));

    if kazanc < enAzKazanc
        break
    end
end
end


function z = adim_at(y, id, H, g, sonum, olcek, alt, ust)
% Verilen sönümle bir adım hesaplar ve sınırların içinde kalan yeni parametreleri döndürür.
% Sınıra dayanmış olup dışarı itilen parametreler dondurulur, adım öbürleriyle yinelenir.
n = numel(id);
etkin = true(1,n);                                         % adımda yer alan parametreler
z = y;

for deneme = 1:4
    % Adım (ölçekli): (H + sönüm*köşegen) * d = -g
    d = zeros(1,n);
    He = H(etkin,etkin);
    d(etkin) = -(He + sonum*diag(diag(He)+1e-6)) \ g(etkin);

    z = y;
    z(id) = z(id) + d.*olcek(id);

    disari = (z(id) < alt(id) | z(id) > ust(id)) & etkin;  % sınır dışına çıkanlar
    if ~any(disari)
        break
    end

    altaItilen = y(id) <= alt(id) & d < 0;                 % zaten alt sınırda, daha aşağı itiliyor
    usteItilen = y(id) >= ust(id) & d > 0;                 % zaten üst sınırda, daha yukarı itiliyor
    etkin = etkin & ~(disari & (altaItilen | usteItilen));
end

z = min(ust, max(alt, z));                                 % kalan taşmaları sınıra çek
end

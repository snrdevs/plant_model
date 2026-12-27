function r = surtunme_artik(p, yasa, z)
% SURTUNME_ARTIK  Bir kayıtta kuvvet dengesinin ne kadar tutmadığını hesaplar [N].
%
%   fark = (sürtünme yasası + atalet) - ölçülen hidrolik kuvvet
%
% Girdi : p     [Fc+ Fc- Fs+ Fs- vs+ vs- b+ b- delta k0 tup tdn M beta tp]
%         yasa  1..4 (surtunme_adim.m)
%         z     bir kayıt (surtunme_verisi çıktısının bir elemanı)
% Çıktı : r     [N] fark; değerlendirilmeyen örneklerde sıfır

% Ölçülen kuvvetle aynı 60 Hz süzgeç (persistent: yalnız ilk çağrıda hesaplanır)
persistent b a
if isempty(b)
    [b, a] = butter(2, 60/500);
end

M  = p(13);                                                % [kg] kütle
tp = p(15);                                                % [s]  basınç kanalının gecikmesi

% Ölçülen hızla sürülen sürtünme yasası
surtunme = filtfilt(b, a, surtunme_kos(z.v, p, yasa));     % [N]

% Atalet kuvveti. Basınç ölçümü tp kadar geç geldiği için ivme de geciktirilir:
%   a(t-tp) ~ a(t) - tp*j(t)
atalet = M*(z.a - tp*z.j);                                 % [N]

r = (surtunme + atalet - z.F).*z.m;
end

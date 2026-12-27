function F = surtunme_sim(v, p, yasa) %#codegen
% SURTUNME_SIM  Sürtünme yasasını ölçülen hız dizisiyle sürer.
%
% Valf ve basınç modeli yoktur: yalnız "bu hızda sürtünme ne olur?" sorusunu yanıtlar.
%
% Girdi : v     [m/s] hız dizisi (1 kHz)
%         p     14 sürtünme parametresi (sırası surtunme_adim.m'de)
%         yasa  1..4 (surtunme_adim.m)
% Çıktı : F     [N] sürtünme kuvveti

N  = numel(v);
F  = zeros(N,1);
Ts = 1e-3;                                                 % [s] kayıt aralığı
Fb = 0;                                                    % [N]   yay kuvveti, sıfırdan başlar
vf = 0;                                                    % [m/s] film durumu, sıfırdan başlar

for i = 1:N
    [Fb, vf, F(i)] = surtunme_adim(v(i), Fb, vf, p, Ts, yasa);
end
end

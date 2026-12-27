function F = surtunme_kos(v, p, yasa)
% SURTUNME_KOS  Sürtünme yasasını hız dizisiyle sürer (surtunme_sim'i çağırır).
%
% Derlenmiş hali varsa onu kullanır; sonuç aynıdır, yalnız daha hızlıdır.
% Girdi ve çıktı: surtunme_sim.m. p'nin yalnız ilk 14 elemanı kullanılır.

if exist('surtunme_sim_mex', 'file') == 3
    F = surtunme_sim_mex(v, p(1:14), yasa);
else
    F = surtunme_sim(v, p(1:14), yasa);
end
end

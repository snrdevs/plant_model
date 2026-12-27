function R = eksen_kos(D, p, na)
% EKSEN_KOS  Bir testi benzetir ve ölçümle farkını hesaplar.
%
% Girdi : D   test kaydı (kayit_al çıktısı)
%         p   34 plant parametresi (par_adlari.m)
%         na  1 ms içindeki alt adım sayısı (verilmezse 10, yani 0,1 ms)
%
% Çıktı R:
%   R.x [m], R.v [m/s], R.pA, R.pB [Pa], R.u [%]   benzetim sonucu
%   R.F  [N]    hidrolik kuvvet A*(pA-pB)
%   R.Ff [N]    sürtünme kuvveti
%   R.w         değerlendirilen örnekler (true/false)
%   R.ex [um], R.ev [mm/s], R.ep [bar]   konum, hız ve yük basıncının RMS farkı

if nargin < 3
    na = 10;
end

A  = 2.0106e-4;                                            % [m^2] piston etkin alanı
Ts = 1e-3;                                                 % [s]   kayıt aralığı

% Denetleyicinin hız süzgeci: 4. derece, 100 Hz Butterworth (n1 betiği gösterir).
% persistent: katsayılar yalnız ilk çağrıda hesaplanır.
persistent pay payda
if isempty(pay)
    [pay, payda] = butter(4, 100/500);
end

% --- Benzetim (derlenmiş hali varsa o kullanılır, çok daha hızlıdır)
if exist('eksen_sim_mex', 'file') == 3
    benzet = @eksen_sim_mex;
else
    benzet = @eksen_sim;
end
[R.x, R.v_ham, R.pA, R.pB, R.u, R.Ff] = benzet(D.r, D.ps, D.pr, p, D.c, D.s0, na);

R.F = A*(R.pA - R.pB);

% Hız, kayıttaki hızla aynı biçimde hesaplanır: konum farkı + süzgeç.
% Aksi halde süzgecin gecikmesi model hatası gibi görünürdü.
R.v = filter(pay, payda, [R.v_ham(1); diff(R.x)/Ts]);

% --- Ölçümle fark (ilk 0,3 s başlangıç etkisi nedeniyle değerlendirilmez)
w = D.t > 0.3;
R.w  = w;
R.ex = 1e6 * rms(R.x(w)-D.x(w));                           % [um]
R.ev = 1e3 * rms(R.v(w)-D.v(w));                           % [mm/s]
R.ep = rms(R.F(w)-D.F(w)) / A / 1e5;                       % [bar]
end

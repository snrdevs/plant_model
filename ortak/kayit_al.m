function D = kayit_al(ad, son, bas)
% KAYIT_AL  Bir test kaydını yükler ve benzetim için gereken bilgileri ekler.
%
% Örnek : D = kayit_al('sinus_1Hz');             ilk 30 s
%         D = kayit_al('tarama_R0', 72, 66);     66-72 s arası
%
% Girdi : ad   veri/kayitlar içindeki dosya adı (.mat yazmadan)
%         son  [s] kullanılacak son an (verilmezse 30; basamaklarda kaydın tamamı alınır)
%         bas  [s] pencerenin başı (verilmezse 0)
%
% Kayda eklenen alanlar:
%   D.F      [N]  hidrolik kuvvet A*(pA-pB)
%   D.u_bias [%]  valfin sıfır kayması (piston dururken gereken komut)
%   D.s0          başlangıç durumu [x, v, pA, pB, u]
%   D.c           [Kp, Ki, u_bias]
%   D.agirlik     yalnız basamaklarda: maliyetteki ağırlık

if nargin < 2
    son = 30;
end

A = 2.0106e-4;                                             % [m^2] piston etkin alanı (iki tarafta eşit)

% --- Kaydı oku
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
yuklenen  = load(fullfile(anaKlasor, 'veri', 'kayitlar', [ad '.mat']));
D   = yuklenen.D;
D.F = A*(D.pA - D.pB);

if strcmp(D.tur, 'basamak')
    % --- BASAMAK KAYDI
    % Değerlendirme t > 0,3 s'de başlar. Zaman kaydırılır ki basamak (0,321 s)
    % değerlendirilen bölümün içinde kalsın.
    D.t = D.t + 0.301;

    D.u_bias  = mean(D.u(end-100:end));                    % basamaktan sonra dururken verilen komut
    D.agirlik = 1;                                         % egitim_kayitlari bunu değiştirir
    D.s0      = [D.x(1), 0, D.pA(1), D.pB(1), D.u(1)];     % duruştan başlar
else
    % --- SÜREKLİ KAYIT
    sonOrnek = min(numel(D.t), round(son*1000));           % 1 kHz: 1000 örnek = 1 s
    D = kes(D, 1, sonOrnek);

    D.u_bias = sifir_kaymasi(D, A);                        % pencere kesilmeden, bütün bölümden

    if nargin > 2                                          % pencerenin başını kes
        ilkOrnek = find(D.t >= bas, 1);
        D = kes(D, ilkOrnek, numel(D.t));
        D.t = D.t - D.t(1);
    end

    D.s0 = [D.x(1), mean(D.v(1:9)), D.pA(1), D.pB(1), D.u(1)];
end

D.c = [D.Kp, D.Ki, D.u_bias];                              % benzetime verilen denetleyici bilgisi
end


function D = kes(D, ilk, son)
% Bütün sinyallerin ilk..son örneklerini alır.
% Boyu zaman vektörüyle aynı olan her alan sinyal sayılır.
ornekSayisi = numel(D.t);
alanlar = fieldnames(D);
for i = 1:numel(alanlar)
    if numel(D.(alanlar{i})) == ornekSayisi
        D.(alanlar{i}) = D.(alanlar{i})(ilk:son);
    end
end
end


function u_bias = sifir_kaymasi(D, A)
% Valfin sıfır kayması: yük debisinin sıfır olduğu komut [%].
%
% Piston hareket ederken komut şu dört terimin toplamı olarak yazılır:
%   u = c1*(debi) + c2*işaret(debi) + c3*(komutun değişimi) + u_bias
% Katsayılar en küçük karelerle bulunur; sabit terim aranan değerdir.
Ts = 1e-3;                                                 % [s] kayıt aralığı

[b, a] = butter(2, 15/500);                                % 15 Hz alçak geçiren süzgeç
suz = @(z) filtfilt(b, a, z);                              % filtfilt: gecikme eklemez

v  = suz(gradient(D.x, Ts));                               % [m/s] hız
pL = suz(D.pA - D.pB);                                     % [Pa]  yük basıncı
u  = suz(D.u);                                             % [%]   komut

% Yük debisi = pistonun süpürdüğü hacim + yağın sıkışması
V0  = A*0.09508 + 6.4e-5;                                  % [m^3] orta konumda oda hacmi (yaklaşık)
BE2 = 3.2e9;                                               % [Pa]  2 x hacim modülü
q   = A*v + V0/BE2*gradient(pL, Ts);                       % [m^3/s]

% Bu debi için gereken eşdeğer komut (yaklaşık valf kazancıyla)
kenarDusumu = max(suz(D.ps-D.pr) - sign(q).*pL, 1e5)/2;    % [Pa] kenar başına basınç düşümü
y = q./sqrt(kenarDusumu)/(3.34e-6*2.5e-4);                 % [%]  K = 3,34e-6; %1 = 0,25 mA

% Yalnız hareketli örnekler (3 mm/s üstü); kayıt uçları alınmaz
w = abs(v) > 3e-3;
w([1:300, end-100:end]) = false;

if nnz(w) > 300
    dudt = gradient(u(w));
    katsayilar = [y(w), sign(y(w)), dudt, ones(nnz(w),1)] \ u(w);
    u_bias = katsayilar(4);
else
    u_bias = median(u);                                    % yeterli hareket yoksa ortanca komut
end
end

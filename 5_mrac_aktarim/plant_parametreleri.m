% PLANT_PARAMETRELERI  plant_mrac.slx modelinin bütün değişkenlerini yükler.
%
% Başka dosyaya ihtiyaç duymaz. Taşımak için iki dosya yeter:
%   plant_parametreleri.m   (bu dosya)
%   plant_mrac.slx          (model)
%
% KULLANIM
%   1) Bu dosyayı çalıştırın
%   2) plant_mrac modelinde Run'a basın
%   Kendi modelinizde: "Plant" bloğunu kopyalayın, önce yine bu dosyayı çalıştırın.
%
% PLANT BLOĞU
%   Girişler : u_perc [%], P_supply_Pa [Pa], P_return_Pa [Pa], F_external_N [N]
%   Çıkışlar : x1 konum [m], x2 hız [m/s], x3 A odası [Pa], x4 B odası [Pa], F_friction [N]
%
% DİKKAT
%   - Çözücü sabit adımlı olmalı: ode4, 1e-4 s (sürtünme bloğu bu adıma göre yazıldı).
%   - Plant komutu sınırlamaz. Kontrolcünüzün çıkışına +-%100 doyma koyun.
%   - Model yüksüz testlerle doğrulandı. F_dis ile yük denemek bir öngörüdür.
%
% Değerler: makalede ve tezde kullanılan referans küme (sonuclar/referans/P_v5.mat).

%% 1) ÇALIŞMA KOŞULU (istediğiniz gibi değiştirin)
P_besleme = 200e5;                      % [Pa] besleme basıncı (testlerde 198-201 bar)
P_donus   = 6e5;                        % [Pa] dönüş basıncı   (testlerde 4-6,5 bar)
U_BIAS    = 2.6;                        % [%]  valfin sıfır kayması; ideal valf için 0
                                        %      sinüs ve üçgen testlerinde 1,3-2,8 arasında değişti
F_dis     = 0;                          % [N]  sabit dış kuvvet; + değer +x hareketine karşı koyar
X0_IC     = 0;                          % [m]   başlangıç konumu (0 = strok ortası, sınır +-0,095)
V0_IC     = 0;                          % [m/s] başlangıç hızı

%% 2) SİLİNDİR VE YAĞ
AEFF      = pi/4*(34e-3^2 - 30e-3^2);   % [m^2] etkin piston alanı (piston 34 mm, mil 30 mm)
L_STROKE  = 190.16e-3;                  % [m]   toplam strok
V01       = AEFF*L_STROKE/2;            % [m^3] orta konumda A odasının süpürülen hacmi
V02       = V01;                        % [m^3] B odası (simetrik silindir)
V_DEAD_V3 = 4.9613478722921684e-05;     % [m^3] oda başına ölü hacim
B_E       = 1.6e9;                      % [Pa]  yağın hacim modülü (kabul)
C_T_V3    = 1.7503118239232894e-13;     % [m^3/(s Pa)] piston sızıntısı
M_EFF     = 4.622024806735114;          % [kg]  hareketli kütle

%% 3) SERVO VALF
K_VALF    = 3.3105432647465441e-06;     % [m^3/(s A Pa^0.5)] debi kazancı
K_KACAK   = 0.39952165499584746;        % [-]     kapanan kenarda kaçağın azalma katsayısı
WV        = 1537.0702861159614;         % [rad/s] valf frekansı
ZV        = 1;                          % [-]     valf sönüm oranı (kabul)
T_DELAY   = 0.0010714359372833505;      % [s]     ölü zaman

x0S       = 0.00030380377373644054;     % [A] besleme kenarının sıfırdaki açıklığı (kaçak)
x0R       = 0.00046263989192370393;     % [A] dönüş kenarının sıfırdaki açıklığı (kaçak)

% Debi eğrisi; sıra modelde sabittir, DEĞİŞTİRMEYİN
PNC = [ 0.73415557869521586             % g0 [-] sıfırdaki bağıl kazanç
        0.0023027878970193574           % ic [A] sıfır bölgesinin genişliği
        1.0894844105533612              % n  [-] geçişin üssü
        x0S
        x0R
        0.0055966276586682162           % i1 [A] negatif yöndeki sapmanın akımı
        0.00053401305055846731          % a1 [A] negatif yöndeki sapma
        0.00044775913475364275          % w1 [A] negatif geçişin genişliği
        0.00068062537889633653          % a2 [A] pozitif yöndeki sapma
        0.0095451702305284838           % i2 [A] pozitif geçişin merkezi
        0.0019904586582258975 ];        % w2 [A] pozitif geçişin genişliği

%% 4) SÜRTÜNME (filmli LuGre)
% Sıra modelde sabittir, DEĞİŞTİRMEYİN
PFR = [ 16.216052543079947              % Fc+   [N]     Coulomb sürtünmesi, +x
        24.691757434280753              % Fc-   [N]     Coulomb sürtünmesi, -x
        35.372324352140168              % Fs+   [N]     statik düzey, +x
        41.069036534109379              % Fs-   [N]     statik düzey, -x
        0.019422873702576855            % vs+   [m/s]   Stribeck hızı, +x
        0.036038967060365849            % vs-   [m/s]   Stribeck hızı, -x
        27.480289160559565              % b+    [N s/m] viskoz sürtünme, +x
        30.379404617705802              % b-    [N s/m] viskoz sürtünme, -x
        1.6200609632058918              % delta [-]     Stribeck üssü
        1474239.8827008347              % k0    [N/m]   ön kayma katılığı
        0.00050582820430841041          % tup   [s]     yağ filminin oluşma süresi
        0.050423430507648588            % tdn   [s]     yağ filminin boşalma süresi
        M_EFF                           % M     [kg]
        -1 ];                           % yasa seçimi: -1 = filmli LuGre
CHF = [0 10];                           % ek yüksek frekans sönümü: kapalı

%% 5) BAŞLANGIÇ DENGESİ (hesaplanır, elle yazmayın)
% Piston dururken bir odaya giren kaçak çıkana eşittir:
%   x0S*sqrt(Ps-P) = x0R*sqrt(P-Pr)
PA0 = (x0S^2*P_besleme + x0R^2*P_donus)/(x0S^2 + x0R^2);   % [Pa] A odası, yaklaşık 64 bar
PB0 = PA0;                                                 % [Pa] B odası
U0  = U_BIAS;                                              % [%]  valf t = 0'da kapalı başlasın

%% 6) ÖRNEK KONTROLCÜ VE REFERANS (yalnız plant_mrac.slx içindeki PI için)
% MRAC'i PI'nın yerine koyduğunuzda Kp, Ki ve PI_IC gereksizdir.
Kp    = 5000;                           % [%/m]     testlerdeki PI
Ki    = 45000;                          % [%/(m s)]
PI_IC = U_BIAS/1000;                    % integratör valf sıfırından başlasın (blok birimi: komut/1000)

t_son = 5;                              % [s] benzetim süresi
t_ref = (0:1e-3:t_son)';                % [s]
r_m   = timeseries(X0_IC + 0.015*(1-cos(2*pi*1*t_ref)), t_ref);   % [m] 1 Hz, 0-30 mm yumuşak kalkış

P_supply_Pa = timeseries(P_besleme*[1;1], [0;t_son]);      % [Pa]
P_return_Pa = timeseries(P_donus*[1;1],   [0;t_son]);      % [Pa]

fprintf('Plant parametreleri yüklendi: %g/%g bar, sıfır kayması %%%g.\n', ...
        P_besleme/1e5, P_donus/1e5, U_BIAS);

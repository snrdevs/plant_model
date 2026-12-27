function V = simulink_degiskenleri(D, p)
% SIMULINK_DEGISKENLERI  Simulink modelinin beklediği bütün değişkenleri hazırlar.
%
% Girdi : D  kayit_al çıktısı (referans, basınçlar, başlangıç durumu)
%         p  34 plant parametresi (par_adlari.m)
% Çıktı : V  her alanı, plantModel_nihai.slx'in workspace'te aradığı bir değişken
%
% DİKKAT: V'nin alan adları modeldeki bloklarda yazılıdır; DEĞİŞTİRMEYİN.

%% 1) SİLİNDİR VE YAĞ (katalog, ölçü ya da kabul)
pistonCapi = 34e-3;                                        % [m]
milCapi    = 30e-3;                                        % [m]
V.AEFF      = pi/4*(pistonCapi^2 - milCapi^2);             % [m^2] etkin alan
V.L_STROKE  = 190.16e-3;                                   % [m]   toplam strok
V.V01       = V.AEFF*V.L_STROKE/2;                         % [m^3] orta konumda A odasının süpürülen hacmi
V.V02       = V.V01;                                       % [m^3] B odası (simetrik silindir)
V.B_E       = 1.6e9;                                       % [Pa]  yağın hacim modülü (kabul)
V.V_DEAD_V3 = p(par_no('Vd'));                             % [m^3] oda başına ölü hacim
V.C_T_V3    = p(par_no('CT'));                             % [m^3/(s Pa)] piston sızıntısı
V.M_EFF     = p(par_no('M'));                              % [kg]  kütle

%% 2) VALF
V.K       = p(par_no('K'));                                % [m^3/(s A Pa^0.5)] debi kazancı
V.k       = p(par_no('k'));                                % [-]     kaçağın azalma katsayısı
V.WV      = p(par_no('wv'));                               % [rad/s] frekans
V.ZV      = p(par_no('zv'));                               % [-]     sönüm oranı
V.T_DELAY = p(par_no('Td'));                               % [s]     ölü zaman
V.PNC     = p(par_no({'g0','ic','n','x0S','x0R','i1','a1','w1','a2','i2','w2'}));   % debi eğrisi
V.U_BIAS  = D.u_bias;                                      % [%]     valfin sıfır kayması
V.U0      = D.u(1);                                        % [%]     ilk komut

%% 3) SÜRTÜNME
V.PFR = p(par_no({'Fc+','Fc-','Fs+','Fs-','vs+','vs-','b+','b-', ...
                  'delta','k0','tup','tdn','M','beta'}));
V.CHF = [0 10];                                            % ek yüksek frekans sönümü: kapalı

%% 4) KONTROLCÜ VE BAŞLANGIÇ
V.Kp    = D.Kp;                                            % [%/m]
V.Ki    = D.Ki;                                            % [%/(m s)]
V.X0_IC = D.s0(1);                                         % [m]   başlangıç konumu
V.V0_IC = D.s0(2);                                         % [m/s] başlangıç hızı
V.PI_IC = D.u(1)/1000 - D.Kp/1000*(D.r(1)-D.x(1));         % integratör: ilk komut ölçülen komuta eşit çıksın
V.F_dis = 0;                                               % [N]   dış kuvvet; pozitif değer +x hareketine karşı koyar

%% 5) SİNYALLER
t = (0:numel(D.t)-1)'*1e-3;                                % [s] benzetim zamanı
V.t_son = t(end);                                          % [s] benzetimin bitişi

zamanSerisi = @(y) timeseries(y, t);
% Besleme/dönüş basıncı kaydı 0,5 ms geç geldiği için öne alınır
oneAl = @(y) interp1(t, y, min(t+0.5e-3, t(end)));

% Modelin girişleri
V.r_m         = zamanSerisi(D.r);                          % [m]  referans
V.P_supply_Pa = zamanSerisi(oneAl(D.ps));                  % [Pa] besleme basıncı
V.P_return_Pa = zamanSerisi(oneAl(D.pr));                  % [Pa] dönüş basıncı

% Oda basınçları: ilk değer başlangıç koşuludur, gerisi yalnız scope'ta görünür
V.PA_Pa = zamanSerisi(D.pA);                               % [Pa]
V.PB_Pa = zamanSerisi(D.pB);                               % [Pa]

% Yalnız scope'ta karşılaştırma için
V.xc_m          = zamanSerisi(D.x);                        % [m]
V.v_mPs         = zamanSerisi(D.v);                        % [m/s]
V.u_perc        = zamanSerisi(D.u);                        % [%]
V.Q_return_m3Ps = zamanSerisi(D.qr);                       % [m^3/s]
end

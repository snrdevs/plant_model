function [x, v, pA, pB, u, Ff] = eksen_sim(r, ps, pr, p, c, s0, na) %#codegen
% EKSEN_SIM  Plant + kontrolcü benzetimi (kapalı çevrim).
%
% Tanımlamadaki bütün benzetimler bu fonksiyonla yapılır.
%
% HESABIN AKIŞI
%   Her 1 ms'de : PI kontrolcü yeni komutu hesaplar
%   Her alt adımda (0,1 ms):
%     1) ölü zaman          komut Td kadar geciktirilir
%     2) makara dinamiği    ikinci derece sistem
%     3) etkin akım         sıfır civarı ve büyük açıklık düzeltmeleri
%     4) valf debisi ve oda basınçları
%     5) sürtünme kuvveti
%     6) hareket            M*dV/dt = A*(P1-P2) - sürtünme
%
% Girdi : r, ps, pr  1 kHz kayıttan referans [m], besleme ve dönüş basıncı [Pa]
%         p          34 plant parametresi (anlamları: par_adlari.m)
%         c          [Kp (%/m), Ki (%/(m s)), valfin sıfır kayması (%)]
%         s0         başlangıç durumu [x (m), v (m/s), pA (Pa), pB (Pa), u (%)]
%         na         1 ms içindeki alt adım sayısı (çift sayı; 10 -> 0,1 ms, 20 -> 0,05 ms)
% Çıktı : 1 kHz'te konum [m], hız [m/s], basınçlar [Pa], komut [%], sürtünme [N]
%
% DİKKAT: Buradaki hesabı değiştirirseniz ortak/derle.m dosyasını çalıştırın;
% betikler derlenmiş hali (eksen_sim_mex) kullanır.

%% 1) SABİTLER
N   = numel(r);                                            % örnek sayısı
Ts  = 1e-3;                                                % [s]   denetleyici adımı
h   = Ts/na;                                               % [s]   plant adımı
A   = 2.0106e-4;                                           % [m^2] piston etkin alanı
BE  = 1.6e9;                                               % [Pa]  yağın hacim modülü (kabul)
akimKatsayisi = 2.5e-4;                                    % [A/%] %1 komut = 0,25 mA

%% 2) PARAMETRELERİ ADLANDIR
Kp    = c(1);                                              % [%/m]     oransal kazanç
Ki    = c(2);                                              % [%/(m s)] integral kazancı
uKayma = c(3);                                             % [%]       valfin sıfır kayması

K     = p(1);                                              % valf debi kazancı
x0S   = p(2);                                              % [A] besleme kenarının sıfırdaki açıklığı (kaçak)
x0R   = p(3);                                              % [A] dönüş kenarının sıfırdaki açıklığı (kaçak)
k     = p(4);                                              % [-] kapanan kenarda kaçağın azalma katsayısı
wv    = p(5);                                              % [rad/s] valf frekansı
zv    = p(6);                                              % [-] valf sönüm oranı
Td    = p(7);                                              % [s] ölü zaman

g0    = p(9);                                              % [-] sıfırdaki bağıl kazanç
ic    = p(10);                                             % [A] sıfır bölgesinin genişliği
us    = p(11);                                             % [-] geçişin üssü (sözlükte n)

i1    = p(8);                                              % [A] negatif büyük açıklık: başladığı akım
a1    = p(30);                                             % [A]                        sapma
w1    = p(31);                                             % [A]                        geçiş genişliği
i2    = p(33);                                             % [A] pozitif büyük açıklık: başladığı akım
a2    = p(32);                                             % [A]                        sapma
w2    = p(34);                                             % [A]                        geçiş genişliği

V0    = A*0.09508 + p(12);                                 % [m^3] orta konumda oda hacmi = süpürülen + ölü hacim
CT    = p(13);                                             % [m^3/(s Pa)] piston sızıntısı
M     = p(14);                                             % [kg] kütle
hizSiniri = p(28);                                         % [A/s] makara hız sınırı (0 = kapalı)

% Sürtünme yasası ve parametreleri (sırası surtunme_adim.m'de)
if p(27) >= 0
    yasa = 4;                                              % elasto-plastik
else
    yasa = 3;                                              % filmli LuGre (seçilen)
end
pSurtunme = [p(15:26) 0 max(0,p(27))];

%% 3) ÇIKTI DİZİLERİ
x  = zeros(N,1);
v  = zeros(N,1);
pA = zeros(N,1);
pB = zeros(N,1);
u  = zeros(N,1);
Ff = zeros(N,1);

%% 4) BAŞLANGIÇ DURUMU
X  = s0(1);                                                % [m]   konum
V  = s0(2);                                                % [m/s] hız
P1 = s0(3);                                                % [Pa]  A odası basıncı
P2 = s0(4);                                                % [Pa]  B odası basıncı
u0 = s0(5);                                                % [%]   ilk komut

% İntegratör: ilk komut, ölçülen ilk komuta eşit çıksın
integral = u0 - Kp*(r(1)-X) - Ki*Ts*(r(1)-X);              % [%]

% Ölü zaman: son 8 ms'nin komutları dairesel bir bellekte tutulur
bellekBoyu = 8*na;
bellek     = ones(bellekBoyu,1)*u0;
yaz        = 1;                                            % sıradaki yazma yeri
gecikme    = min(bellekBoyu-3, Td/h);                      % ölü zaman, alt adım cinsinden
gecikmeTam = floor(gecikme);                               % tam kısmı
gecikmeKesir = gecikme - gecikmeTam;                       % kesirli kısmı (ara değer için)

makara    = akimKatsayisi*(u0-uKayma);                     % [A]   makara konumu (akım eşdeğeri)
makaraHiz = 0;                                             % [A/s] makara hızı

% Sürtünme durumları
if V >= 0
    yay = p(15)*min(1, abs(V)/1e-3);                       % [N] yay kuvveti, +x yönü
else
    yay = -p(16)*min(1, abs(V)/1e-3);                      % [N] yay kuvveti, -x yönü
end
film = V;                                                  % [m/s] yağ filmi durumu

% Basınç kaydı konumdan 0,5 ms geridedir; kaydedilecek değerler burada bekler
P1kayit = P1;
P2kayit = P2;

%% 5) ZAMAN DÖNGÜSÜ
for n = 1:N

    % ===== KONTROLCÜ (1 kHz): PI, komut +-%100 ile sınırlı =====
    hata     = r(n) - X;                                   % [m]
    integral = integral + Ki*Ts*hata;                      % [%]
    komut    = min(100, max(-100, Kp*hata + integral));    % [%]

    % ===== KAYIT =====
    x(n)  = X;
    v(n)  = V;
    pA(n) = P1kayit;
    pB(n) = P2kayit;
    u(n)  = komut;

    % Besleme/dönüş kaydı da 0,5 ms geç geldiği için bir sonraki örnek
    % bu 1 ms'lik aralığın ortasına karşılık gelir.
    sonraki = min(N, n+1);
    PS = ps(sonraki);                                      % [Pa] besleme basıncı
    PR = pr(sonraki);                                      % [Pa] dönüş basıncı

    surtunmeOrt = 0;                                       % [N] sürtünmenin 1 ms ortalaması

    for j = 1:na

        % ----- 1) Ölü zaman -----
        bellek(yaz) = komut;

        oku1 = yaz - gecikmeTam;                           % Td kadar önceki yer
        if oku1 < 1
            oku1 = oku1 + bellekBoyu;                      % bellek dairesel: başa dönülür
        end
        oku2 = oku1 - 1;                                   % bir önceki yer
        if oku2 < 1
            oku2 = bellekBoyu;
        end
        gecikenKomut = (1-gecikmeKesir)*bellek(oku1) + gecikmeKesir*bellek(oku2);   % [%]

        yaz = yaz + 1;
        if yaz > bellekBoyu
            yaz = 1;
        end

        % ----- 2) Makara dinamiği: ikinci derece, yarı örtük adım -----
        makaraHedef = akimKatsayisi*(gecikenKomut-uKayma);        % [A]
        makaraHiz   = (makaraHiz + h*wv^2*(makaraHedef - makara)) ...
                      / (1 + 2*zv*wv*h + h^2*wv^2);        % [A/s]
        if hizSiniri > 0
            makaraHiz = max(-hizSiniri, min(hizSiniri, makaraHiz));
        end
        makara = makara + h*makaraHiz;                     % [A]

        % ----- 3) Etkin akım -----
        % Sıfır civarında kazanç g0'a düşer
        ie = makara*(1 - (1-g0)*exp(-(abs(makara)/ic)^us));           % [A]
        % Büyük açıklıkta debi beklenenden fazladır (yumuşak geçişli iki ek terim)
        ie = ie - a1/(1+exp((makara+i1)/w1)) + a2/(1+exp(-(makara-i2)/w2));   % [A]
        a  = abs(ie);                                      % [A] açılan kenarın akımı

        % ----- 4) Valf debisi ve oda basınçları -----
        % Basınç hızlı değiştiği için adım ikiye bölünür (kararlılık)
        for m = 1:2
            % Kenarlardaki basınç düşümünün karekökü (ters akış sayılmaz)
            besleA = sqrt(max(0, PS-P1));                  % besleme -> A
            donusA = sqrt(max(0, P1-PR));                  % A -> dönüş
            besleB = sqrt(max(0, PS-P2));                  % besleme -> B
            donusB = sqrt(max(0, P2-PR));                  % B -> dönüş

            % Açılan kenarın açıklığı x0+a, kapanan kenarınki x0^2/(x0+k*a)
            if ie >= 0                                     % + akım: besleme->A ve B->dönüş açılır
                Q1 = K*(besleA*(x0S+a)           - donusA*x0R^2/(x0R+k*a));   % [m^3/s] A odasına giren
                Q2 = K*(besleB*x0S^2/(x0S+k*a)   - donusB*(x0R+a));           % [m^3/s] B odasına giren
            else                                           % - akım: besleme->B ve A->dönüş açılır
                Q1 = K*(besleA*x0S^2/(x0S+k*a)   - donusA*(x0R+a));
                Q2 = K*(besleB*(x0S+a)           - donusB*x0R^2/(x0R+k*a));
            end

            sizinti = CT*(P1-P2);                          % [m^3/s] A'dan B'ye

            % Süreklilik: dP/dt = BE/hacim * (giren debi - hacim artışı -+ sızıntı)
            P1 = P1 + h/2*BE/(V0+A*X)*(Q1 - A*V - sizinti);
            P2 = P2 + h/2*BE/(V0-A*X)*(Q2 + A*V + sizinti);
        end

        if j == na/2                                       % 1 ms'nin ortası: bir sonraki örnekte
            P1kayit = P1;                                  % kaydedilecek basınç
            P2kayit = P2;
        end

        % ----- 5) Sürtünme -----
        [yay, film, surtunme] = surtunme_adim(V, yay, film, pSurtunme, h, yasa);
        surtunmeOrt = surtunmeOrt + surtunme/na;

        % ----- 6) Hareket -----
        V = V + h/M*(A*(P1-P2) - surtunme);                % [m/s]
        X = X + h*V;                                       % [m]

        if ~(abs(X) < 0.2)                                 % kötü parametrelerde sayısal taşmayı durdur
            X = 0.2;
            V = 0;
        end
    end

    Ff(n) = surtunmeOrt;
end
end

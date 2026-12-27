function [Fb, vf, F] = surtunme_adim(v, Fb, vf, p, h, yasa) %#codegen
% SURTUNME_ADIM  Sürtünme yasasını bir adım (h saniye) ilerletir.
%
% Tanımlama (1 ms adım) ve benzetim (0,1 ms adım) aynı kodu kullanır.
%
% MODEL
%   Temas yüzeyi, kaymadan önce esneyen küçük yaylar (kıllar) gibi davranır.
%   Toplam sürtünme = yay kuvveti (Fb) + viskoz sürtünme (b*v).
%   Yay kuvveti, kayma sürdükçe Stribeck düzeyine (g) yaklaşır.
%   Filmli yasalarda g hıza hemen değil, yağ filmi oluştukça/boşaldıkça uyar.
%
% Girdi : v     [m/s] hız
%         Fb    [N]   yay kuvveti (durum)
%         vf    [m/s] yağ filmi durumu
%         p     [Fc+ Fc- Fs+ Fs- vs+ vs- b+ b- delta k0 tup tdn M beta]
%         h     [s]   adım
%         yasa  1 statik Stribeck, 2 LuGre, 3 filmli LuGre (SEÇİLEN), 4 filmli elasto-plastik
% Çıktı : Fb, vf yeni durumlar;  F [N] toplam sürtünme
%
% DİKKAT: Buradaki hesabı değiştirirseniz ortak/derle.m dosyasını çalıştırın.

%% 1) HAREKET YÖNÜNÜN PARAMETRELERİ
if v >= 0
    Fc = p(1);  Fs = p(3);  vs = p(5);  b = p(7);          % +x yönü
    yon = 1;
else
    Fc = p(2);  Fs = p(4);  vs = p(6);  b = p(8);          % -x yönü
    yon = -1;
end
delta = p(9);                                              % [-]   Stribeck eğrisinin üssü
k0    = p(10);                                             % [N/m] yay katılığı (yasa 1'de yumuşatma hızı [m/s])
tup   = p(11);                                             % [s]   filmin oluşma süresi
tdn   = p(12);                                             % [s]   filmin boşalma süresi
beta  = p(14);                                             % [-]   elasto-plastik oran

hiz = abs(v);                                              % [m/s] hızın büyüklüğü

%% 2) STRIBECK EĞRİSİ: kararlı kaymada varılacak düzey
if yasa <= 2
    egriHizi = hiz;                                        % film yok: eğri hızı hemen izler
else
    egriHizi = max(0, yon*vf);                             % film var: eğri film durumunu izler
end
g = Fc + (Fs-Fc)*exp(-(egriHizi/vs)^delta);                % [N]

%% 3) STATİK YASA: durum yok, hesap burada biter
if yasa == 1
    Fb = g*tanh(v/k0);                                     % tanh: işaret(v)'nin yumuşatılmış hali
    F  = Fb + b*v;
    return
end

%% 4) YAY KUVVETİ
yol = hiz*h;                                               % [m] bu adımda alınan yol
z   = yon*Fb;                                              % [N] hareket yönünde ölçülen yay kuvveti

if yasa <= 3
    % LuGre: dz/dyol = k0*(1 - z/g). Adım boyunca g sabit alınınca kesin çözüm:
    z = g + (z-g)*exp(-k0*yol/g);
else
    % Elasto-plastik: z < beta*g iken yalnız esneme, sonra kayma
    esik         = beta*g;                                 % [N] kaymanın başladığı düzey
    kaymaUzunlugu = (1-beta)*g/k0;                         % [m]

    if z < esik                                            % esnek bölge
        kalanYol = (esik-z)/k0;                            % [m] kaymaya kadar kalan yol
        if yol <= kalanYol
            z = z + k0*yol;                                % adım esnek bölgede bitiyor
        else
            z = g + (esik-g)*exp(-(yol-kalanYol)/kaymaUzunlugu);   % adım içinde kaymaya geçiyor
        end
    else                                                   % kayma bölgesi
        z = g + (z-g)*exp(-yol/kaymaUzunlugu);
    end
end
Fb = yon*z;

%% 5) YAĞ FİLMİ: hızı gecikmeyle izler
if hiz > yon*vf
    tau = tup;                                             % hızlanırken film oluşur
else
    tau = tdn;                                             % yavaşlarken film boşalır
end
vf = v + (vf-v)*exp(-h/tau);                               % birinci derece gecikmenin kesin çözümü

%% 6) TOPLAM SÜRTÜNME
F = Fb + b*v;
end

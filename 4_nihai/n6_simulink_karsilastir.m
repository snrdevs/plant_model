% N6_SIMULINK_KARSILASTIR  Simulink sonucunu ölçümle aynı grafiğe çizer.
%
% n5_simulink_hazirla.m ve Run'dan SONRA çalıştırın.
% Kullandığı değişkenler: D_n5 (n5'in hazırladığı test) ve out (Run'ın sonucu).
% RMS farkları ekrana yazar, dört grafik çizer: konum, fark, hız, yük basıncı.

%% 1) DENETİM: önceki adımlar yapıldı mı?
if ~exist('D_n5','var') || ~isfield(D_n5,'s0')
    error('Önce n5_simulink_hazirla.m dosyasını çalıştırın.');
end
if ~exist('out','var')
    error('Sonuç yok: Simulink''te Run tuşuna basın ve bitmesini bekleyin.');
end

%% 2) SONUCU OKU VE FARKLARI YAZ
S = simulink_oku(out, D_n5);
zaman = D_n5.t - D_n5.t(1);                                % [s]
olcumVar = ~D_n5.kendi_ref;                                % kendi referansınızda ölçüm yoktur
barBasinaN = 20.106;                                       % [N/bar] A*1e5: kuvveti bara çevirir

if olcumVar
    fprintf('%s: konum %.1f um, hız %.2f mm/s, yük basıncı %.2f bar (RMS fark)\n', ...
            D_n5.ad, S.ex, S.ev, S.ep);
else
    fprintf('Kendi referansınız: izleme hatası %.1f um RMS\n', 1e6*rms(D_n5.r-S.x));
end

%% 3) GRAFİK
figure('Color','w', 'Name',D_n5.ad);
tiledlayout(4, 1, 'TileSpacing','compact');
eks = gobjects(1,4);                                       % eksenler (en sonda birbirine bağlanır)

% Konum
eks(1) = nexttile;
plot(zaman, 1e3*D_n5.r, ':', zaman, 1e3*S.x, 'b');
hold on; grid on;
if olcumVar
    plot(zaman, 1e3*D_n5.x, 'k--');
    legend('referans', 'model', 'ölçüm');
else
    legend('referans', 'model');
end
ylabel('x (mm)');

% Fark: ölçüm varsa model hatası, yoksa izleme hatası
eks(2) = nexttile;
if olcumVar
    plot(zaman, 1e6*(S.x-D_n5.x), 'b');
    ylabel('model - ölçüm (\mum)');
else
    plot(zaman, 1e6*(D_n5.r-S.x), 'b');
    ylabel('r - x (\mum)');
end
grid on;

% Hız
eks(3) = nexttile;
plot(zaman, 1e3*S.v, 'b');
hold on; grid on;
if olcumVar
    plot(zaman, 1e3*D_n5.v, 'k--');
end
ylabel('v (mm/s)');

% Yük basıncı
eks(4) = nexttile;
plot(zaman, S.F/barBasinaN, 'b');
hold on; grid on;
if olcumVar
    plot(zaman, D_n5.F/barBasinaN, 'k--');
end
ylabel('P_L (bar)');
xlabel('t (s)');

linkaxes(eks, 'x');                                        % yakınlaştırma dört grafikte birlikte olsun

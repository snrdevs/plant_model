% K1_SEKILLER  Kitaptaki öğretici şekilleri gerçek kayıtlar ve modelle üretir.
%
% Şekiller makaledeki (referans) parametrelerle çizilir.
% Girdi : veri/kayitlar, sonuclar/referans
% Çıktı : kitap/sekiller/k_*.png ve ekrana yazılan sayılar (kitapta kullanılır)
% Süre  : birkaç dakika (maliyet haritası paralel hesaplanır)

%% 0) HAZIRLIK
kitapKlasoru = fileparts(mfilename('fullpath'));
addpath(fileparts(kitapKlasoru));
Y = baslat;
hedef = fullfile(kitapKlasoru, 'sekiller');
yaz = @(sekil,ad) exportgraphics(sekil, fullfile(hedef,[ad '.png']), 'Resolution',170);
p  = nihai_parametreler('referans');
al = @(ad) p(par_no(ad));
barBasinaN = 20.106;                                       % [N/bar]
set(groot, 'defaultAxesFontSize',9, 'defaultLineLineWidth',1.2);

%% 1) BİR KAYDIN BÜTÜN SİNYALLERİ (1 Hz sinüs)
D = kayit_al('sinus_1Hz', 30);
w = D.t > 2 & D.t < 4;
f = yeni_sekil(900, 620);
tiledlayout(5, 1, 'TileSpacing','compact');
ciz = {1e3*D.r,1e3*D.x,'konum (mm)'; [],1e6*(D.r-D.x)/1e3,'r - x (mm)'; [],1e3*D.v,'hız (mm/s)'; ...
       [],D.u,'komut (%)'; D.pA/1e5,D.pB/1e5,'basınç (bar)'};
for i = 1:5
    nexttile; hold on; grid on; box on;
    if ~isempty(ciz{i,1}); plot(D.t(w), ciz{i,1}(w), 'r'); end
    plot(D.t(w), ciz{i,2}(w), 'k');
    ylabel(ciz{i,3});
    if i == 1; legend('referans','ölçüm', 'Location','eastoutside'); end
    if i == 5; legend('A odası','B odası', 'Location','eastoutside'); end
end
xlabel('t (s)');
yaz(f, 'k_kayit');

%% 2) VALF: AÇILAN VE KAPANAN KENAR, ETKİN AKIM
i = linspace(-3, 3, 1201);                                 % [mA]
x0 = 1e3*al('x0S');
f = yeni_sekil(950, 320);
tiledlayout(1, 3, 'TileSpacing','compact');
nexttile; hold on; grid on; box on;
plot(i, acik_kapali(i, x0, al('k')), 'b');
plot(i, acik_kapali(-i, x0, al('k')), 'r');
plot(i, max(0,i), 'k:');
xlabel('i (mA)'); ylabel('eşdeğer açıklık (mA)'); title('(a) kenar açıklıkları');
legend('besleme \rightarrow A', 'besleme \rightarrow B', 'ideal valf', 'Location','north');
nexttile; hold on; grid on; box on;
ie = etkin_akim(1e-3*i, p);
plot(i, i, 'k:', i, 1e3*ie, 'b');
xlabel('i (mA)'); ylabel('i_e (mA)'); title('(b) sıfır civarı');
nexttile; hold on; grid on; box on;
g = linspace(-20, 20, 2001);
plot(g, 1e3*etkin_akim(1e-3*g, p) - g, 'b');
xlabel('i (mA)'); ylabel('i_e - i (mA)'); title('(c) bütün aralık');
yaz(f, 'k_valf');

%% 3) SÜRTÜNME: STRIBECK, ÖN KAYMA, YAĞ FİLMİ
f = yeni_sekil(950, 320);
tiledlayout(1, 3, 'TileSpacing','compact');
v = linspace(0, .3, 2000);
nexttile; hold on; grid on; box on;
Fk = al('Fc+') + (al('Fs+')-al('Fc+'))*exp(-(v/al('vs+')).^al('delta'));
plot(1e3*v, Fk + al('b+')*v, 'b', 1e3*v, Fk, 'b--', 1e3*v, al('b+')*v, 'k:');
xlabel('v (mm/s)'); ylabel('F (N)'); title('(a) kararlı kayma, +x');
legend('toplam', 'g(v)', 'b v', 'Location','east');
% Ön kayma ve film: yasa, bilinen bir sinüs hızla sürülür
pF = p([15:26 14 27]);
t = (0:1e-3:3)';
for q = 1:2
    nexttile; hold on; grid on; box on;
    if q == 1
        vv = 2e-3*sin(2*pi*t);                             % yavaş hareket
        xx = cumsum(vv)*1e-3;
        F3 = surtunme_kos(vv, pF, 3);
        w = t > 1.9 & t < 3;
        plot(1e6*(xx(w)-min(xx(w))), F3(w), 'b');
        xlabel('konum (\mum)'); ylabel('F_f (N)'); title('(b) yön değişimi');
    else
        vv = .1*sin(2*pi*2*t);
        w = t > 2 & t <= 2.5;
        F3 = surtunme_kos(vv, pF, 3);
        F2 = surtunme_kos(vv, pF, 2);
        plot(1e3*vv(w), F3(w), 'b', 1e3*vv(w), F2(w), 'k:');
        xlabel('v (mm/s)'); ylabel('F_f (N)'); title('(c) yağ filminin belleği');
        legend('filmli', 'filmsiz', 'Location','northwest');
    end
end
yaz(f, 'k_surtunme');

%% 4) PARAMETRE OYNATMA: 10 mm basamakta yük basıncı
D = kayit_al('basamak_PI_10mm');
w = D.t > .315 & D.t < .40;
oynat = {'Vd', [.5 1 1.5], '%.0f cm^3', 1e6, 'ölü hacim V_d'
         'M',  [.75 1 1.25], '%.1f kg', 1, 'kütle M'
         'CT', [1 6.5 15], '%.1f\\times10^{-13}', 1e13, 'sızıntı C_T'};
f = yeni_sekil(950, 330);
tiledlayout(1, 3, 'TileSpacing','compact');
renk = {'r','b','m'};
for q = 1:3
    nexttile; hold on; grid on; box on;
    plot(1e3*(D.t(w)-.321), D.F(w)/barBasinaN, 'k', 'LineWidth',1.8);
    etiket = {'ölçüm'};
    for c = 1:3
        z = p; z(par_no(oynat{q,1})) = z(par_no(oynat{q,1}))*oynat{q,2}(c);
        R = eksen_kos(D, z);
        plot(1e3*(D.t(w)-.321), R.F(w)/barBasinaN, renk{c});
        etiket{end+1} = sprintf(oynat{q,3}, oynat{q,4}*z(par_no(oynat{q,1}))); %#ok<SAGROW>
        fprintf('%s x%.2f: konum %.0f um, basınç %.2f bar\n', oynat{q,1}, oynat{q,2}(c), R.ex, R.ep);
    end
    ylim([-60 90]);
    xlabel('basamaktan sonra (ms)'); ylabel('P_L (bar)'); title(oynat{q,5});
    legend(etiket);
end
yaz(f, 'k_oynatma');

%% 5) BİR BASAMAĞIN ANATOMİSİ: +160 mm
D = kayit_al('basamak_P_10_arti_160mm');
R = eksen_kos(D, p);
w = D.t > .30 & D.t < .55;
f = yeni_sekil(900, 520);
tiledlayout(4, 1, 'TileSpacing','compact');
ciz = {1e3*D.x,1e3*R.x,'konum (mm)'; 1e3*D.v,1e3*R.v,'hız (mm/s)'; ...
       D.F/barBasinaN,R.F/barBasinaN,'P_L (bar)'; D.u,R.u,'komut (%)'};
for q = 1:4
    nexttile; hold on; grid on; box on;
    plot(1e3*(D.t(w)-.321), ciz{q,1}(w), 'k', 1e3*(D.t(w)-.321), ciz{q,2}(w), 'b');
    ylabel(ciz{q,3});
    if q == 1; legend('ölçüm','model', 'Location','southeast'); end
end
xlabel('basamaktan sonra (ms)');
yaz(f, 'k_basamak160');

%% 6) MALİYET: TEK PARAMETRE KESİTLERİ VE wv-Td HARİTASI
TR = egitim_kayitlari(5);
J0 = maliyet(p, TR);
fprintf('Referans maliyet %.4f\n', J0);
f = yeni_sekil(950, 340);
tiledlayout(1, 3, 'TileSpacing','compact');
nexttile; hold on; grid on; box on;
adlar = {'K','Vd','CT'};
carpan = linspace(.8, 1.2, 13);
for q = 1:3
    J = zeros(size(carpan));
    parfor c = 1:numel(carpan)
        z = p; z(par_no(adlar{q})) = z(par_no(adlar{q}))*carpan(c);
        J(c) = maliyet(z, TR);
    end
    plot(100*(carpan-1), J, '.-');
    fprintf('%s: -%%20 -> J %.2f, +%%20 -> J %.2f\n', adlar{q}, J(1), J(end));
end
ylim([8 30]);
xlabel('parametredeki değişim (%)'); ylabel('maliyet J'); legend('K','V_d','C_T', 'Location','north');
title('(a) tek parametre');
wvE = linspace(1000, 2400, 21);
TdE = linspace(.4, 1.8, 21);
[WV, TD] = meshgrid(wvE, TdE);
Jh = zeros(size(WV));
parfor c = 1:numel(WV)
    z = p; z(par_no('wv')) = WV(c); z(par_no('Td')) = 1e-3*TD(c);
    Jh(c) = maliyet(z, TR);
end
nexttile([1 2]); hold on; box on;
contourf(WV, TD, log10(Jh), 24, 'LineStyle','none');
cb = colorbar; cb.Label.String = 'log_{10} J';
plot(al('wv'), 1e3*al('Td'), 'wo', 'MarkerFaceColor','r');
sabit = 1e3*al('Td') + 2e3/al('wv');                       % [ms] toplam gecikme Td + 2/wv
plot(wvE, sabit - 2e3./wvE, 'w--');
ylim([.4 1.8]);
xlabel('\omega_v (rad/s)'); ylabel('T_d (ms)');
title('(b) iki parametre birlikte');
fprintf('Td + 2/wv = %.2f ms\n', sabit);
yaz(f, 'k_maliyet');

%% 7) SÜZGEÇ GECİKMESİ
D = kayit_al('basamak_PI_10mm');
[b4, a4] = butter(4, 100/500);
[b2, a2] = butter(2, 100/500);
ham = [0; diff(D.x)]/1e-3;
w = D.t > .315 & D.t < .37;
f = yeni_sekil(700, 300);
hold on; grid on; box on;
plot(1e3*(D.t(w)-.321), 1e3*ham(w), 'Color',[.6 .6 .6]);
nedensel   = filter(b4, a4, ham);                          % denetleyicinin yaptığı: gecikir
gecikmesiz = filtfilt(b2, a2, ham);                        % ileri-geri: gecikmez
plot(1e3*(D.t(w)-.321), 1e3*gecikmesiz(w), 'b');
plot(1e3*(D.t(w)-.321), 1e3*nedensel(w), 'r');
xlabel('basamaktan sonra (ms)'); ylabel('hız (mm/s)');
legend('konum farkı / T_s', 'filtfilt (gecikmesiz)', 'filter (kaydedilen hız)');
yaz(f, 'k_suzgec');
disp('Şekiller hazır.');

%% YARDIMCI FONKSİYONLAR

function f = yeni_sekil(en, boy)
f = figure('Color','w', 'Visible','off', 'Position',[50 50 en boy]);
end


function y = acik_kapali(i, x0, k)
% Bir kenarın eşdeğer açıklığı: i > 0 iken açılır, i < 0 iken kapanır.
y = (x0 + max(0,i)).*(i >= 0) + x0^2./(x0 + k*abs(i)).*(i < 0);
end


function ie = etkin_akim(i, p)
% eksen_sim.m içindeki etkin akım hesabı (i ve ie amper)
al = @(ad) p(par_no(ad));
ie = i.*(1 - (1-al('g0'))*exp(-(abs(i)/al('ic')).^al('n'))) ...
     - al('a1')./(1+exp((i+al('i1'))/al('w1'))) ...
     + al('a2')./(1+exp(-(i-al('i2'))/al('w2')));
end


function J = maliyet(p, TR)
r = artik_hesapla(p, TR);
J = r'*r;
end

% =========================================================================
%  MOOG 761 Serisi - H10 Servo Valf Statik Modeli
%  Referans: Eryilmaz & Wilson (2000), "Modeling the Internal Leakage of
%            Hydraulic Servovalves", ASME J. Dyn. Syst. Meas. Control
%
%  Valf   : MOOG G761 Serisi, H10 model
%  Test   : Coiller seri konfigürasyon, I_max = 25 mA
%  Tarih  : 2026-06
% =========================================================================

clear; clc; close all;

%% ========================================================================
%  1. BİRİM DÖNÜŞÜM SABİTLERİ
% =========================================================================
psi2Pa  = 6894.757;          % psi  → Pa
bar2Pa  = 1e5;               % bar  → Pa
Pa2bar  = 1 / bar2Pa;        % Pa   → bar
lpm2m3s = 1 / 60000;         % l/dk → m³/s
m3s2lpm = 60000;             % m³/s → l/dk

%% ========================================================================
%  2. KATALOG VERİLERİ — MOOG 761 Serisi H10
%     Kaynak: Moog CDL6642, Rev. M, Nisan 2024
%     Ölçüm koşulu: 210 bar (3000 psi), 32 mm²/s, 40 °C
% =========================================================================
I_max_cat       = 25e-3;             % [A]     Nominal akım (seri coil)
Q_rated_cat     = 10 * lpm2m3s;     % [m³/s]  Nominal debi @ 35 bar spool land
dP_rated_cat    = 35 * bar2Pa;      % [Pa]    Spool land basınç düşümü
Ps_cat          = 210 * bar2Pa;     % [Pa]    Katalog ölçüm basıncı
Q_leak_typ_cat  = 1.5 * lpm2m3s;   % [m³/s]  Tipik iç kaçak (katalog)
Q_leak_max_cat  = 2.0 * lpm2m3s;   % [m³/s]  Maks. toplam kaçak - axis cut
Q_pilot_min_cat = 0.45 * lpm2m3s;  % [m³/s]  Min. pilot debi (katalog)
Q_pilot_max_cat = 0.80 * lpm2m3s;  % [m³/s]  Maks. pilot debi (katalog)

%% ========================================================================
%  3. TEST KOŞULLARI
% =========================================================================
Ps          = 2980 * psi2Pa;   % [Pa]  Test besleme basıncı (~205 bar)
Pr          = 0;               % [Pa]  Tank / dönüş hattı basıncı
dP_flowtest = 1032 * psi2Pa;  % [Pa]  Debi kazancı testi deltaP (~71 bar)

%% ========================================================================
%  4. TEST VERİLERİNİ YÜKLE
% =========================================================================
dataPath = 'C:\_PhD\4_Tez\3_Tests\1_TestData\ServoValf_TestSonuclari\data_5329\servoData.mat';
load(dataPath);

% Debi kazancı testi
I_fg  = flowGainCurrent_A;           % [A]
Q_fg  = flowGainFlow_lpm * lpm2m3s;  % [m³/s]

% Basınç kazancı testi
I_pg  = pressureGainCurrent_A;               % [A]
PL_pg = pressureGainPressure_bar * bar2Pa;   % [Pa]

% İç kaçak debisi testi
I_lk  = leakageCurrent_filtered_A;           % [A]
Q_lk  = leakageFlow_filtered_lpm * lpm2m3s;  % [m³/s]

%% ========================================================================
%  5. PARAMETRE TANILAMA (Model Katsayılarını Test Verisinden Hesapla)
% =========================================================================

% --- 5a. Debi kazanç katsayısı K ---
%   Q = K * I * sqrt(dP)  =>  K = sqrt(2)*Q_max / (sqrt(dP)*I_max)
Q_max_test = max(abs(Q_fg));
K = sqrt(2) * Q_max_test / (sqrt(dP_flowtest) * I_max_cat);

% --- 5b. Dara kaçak (pilot/drenaj, P→T) ---
%   Q_drain = K_drain * sqrt(Ps - Pr)
%   Test verisi: Q_tare ≈ 0.64 l/dk @ Ps=2980 psi (min. leakage, tam kapalı)
Q_tare  = 0.64 * lpm2m3s;                 % [m³/s]  Test ölçümü
K_drain = Q_tare / sqrt(Ps - Pr);         % [m³/s/Pa^0.5]

% --- 5c. Gerçek iç kaçak (dara çıkarılmış) ---
Qs_test    = Q_lk - Q_tare;               % [m³/s]
Qs_at_x0   = max(Qs_test);               % [m³/s]  Sıfır noktasındaki maks. kaçak

% --- 5d. Sıfır konumu eşdeğer akım x0 ---
%   Qs(x0) = sqrt(2)*K*sqrt(Ps)*2*x0 / sqrt(2)  =>  Qs = sqrt(2)*K*sqrt(Ps)*x0
x0 = Qs_at_x0 / (sqrt(2) * K * sqrt(Ps - Pr));

% --- 5e. Simetri bozukluğu katsayısı k ---
%   Basınç kazancı verisindeki PL@x0 değerinden hesapla
PL_at_x0 = 193 * bar2Pa;   % [Pa]  Basınç kazancı eğrisinden elde edilen değer
k = 0.5 * sqrt((Ps - Pr + PL_at_x0) / (Ps - Pr - PL_at_x0)) - 1;

% --- Özet ---
fprintf('============================================\n');
fprintf('  Model Parametreleri (Tanılanmış)\n');
fprintf('============================================\n');
fprintf('  K        = %.4e  [m³/(s·Pa^0.5·A)]\n', K);
fprintf('  K_drain  = %.4e  [m³/(s·Pa^0.5)]\n', K_drain);
fprintf('  x0       = %.4f  [mA]\n', x0*1e3);
fprintf('  k        = %.4f  [-]\n', k);
fprintf('  Qs@null  = %.4f  [l/dk]\n', Qs_at_x0*m3s2lpm);
fprintf('  Q_tare   = %.4f  [l/dk]\n', Q_tare*m3s2lpm);
fprintf('============================================\n\n');

%% ========================================================================
%  6. MODEL SİMÜLASYONU — Eryilmaz & Wilson (2000)
% =========================================================================
I_sim = linspace(-I_max_cat, I_max_cat, 8000);  % [A] Akım tarama aralığı

% Yardımcı fonksiyon f(I) — Denklem (bkz. makale Eq. 14-15)
%   f(I) = (1 + |I|/x0)^2 * (1 + k*|I|/x0)^2
f_I = (1 + abs(I_sim)/x0).^2 .* (1 + k*abs(I_sim)/x0).^2;

% 6a. İç kaçak debisi modeli
%   Qs(I) = 2*K*sqrt(Ps-Pr)*(x0+|I|) / sqrt(1 + f(I))
Qs_model = 2 * K * sqrt(Ps - Pr) .* (x0 + abs(I_sim)) ./ sqrt(1 + f_I);

% Toplam P→T debisi (iç kaçak + dara/pilot)
Q_total_model = Qs_model + Q_tare;

% 6b. Yük basıncı modeli (Basınç kazancı)
%   PL(I) = (f(I)-1)/(f(I)+1) * (Ps-Pr) * sign(I)
PL_model = ((f_I - 1) ./ (f_I + 1)) .* (Ps - Pr) .* sign(I_sim);

% 6c. Debi kazancı modeli (sıfır yük, test deltaP'de)
%   Q(I) = K_flow * I * sqrt(dP)
%   K_flow: debi kazancı katsayısı (K ile karıştırma — K içinde sqrt(2) var)
K_flow = Q_max_test / (sqrt(dP_flowtest) * I_max_cat);
Q_flow_model = K_flow * I_sim * sqrt(dP_flowtest);

%% ========================================================================
%  7. DARA KAÇAK MODELİ — Basınç Doğrulaması (P→T)
%     Q_drain = K_drain * sqrt(Ps - Pr)
%     Katalog pilot debisi: 0.45–0.80 l/dk @ 210 bar
% =========================================================================
Ps_sweep = linspace(0, 350, 1000) * bar2Pa;       % [Pa]
Q_drain_sweep = K_drain * sqrt(Ps_sweep);          % [m³/s]

% Katalog referans noktaları (210 bar)
Q_drain_cat_min = Q_pilot_min_cat;   % 0.45 l/dk
Q_drain_cat_max_val = Q_pilot_max_cat; % 0.80 l/dk
% Model tahmini @ 210 bar
Q_drain_at_cat = K_drain * sqrt(Ps_cat);

fprintf('============================================\n');
fprintf('  Dara Kaçak Doğrulaması\n');
fprintf('============================================\n');
fprintf('  Test   @ %.0f bar : %.3f l/dk\n', Ps/bar2Pa, Q_tare*m3s2lpm);
fprintf('  Model  @ 210 bar  : %.3f l/dk\n', Q_drain_at_cat*m3s2lpm);
fprintf('  Katalog@ 210 bar  : %.2f – %.2f l/dk\n', Q_pilot_min_cat*m3s2lpm, Q_pilot_max_cat*m3s2lpm);
if Q_drain_at_cat >= Q_pilot_min_cat && Q_drain_at_cat <= Q_pilot_max_cat
    fprintf('  Sonuç  : KATALOG SINIRI İÇİNDE ✓\n');
else
    fprintf('  Sonuç  : Katalog sınırı dışında — parametreyi gözden geçirin.\n');
end
fprintf('============================================\n\n');

%% ========================================================================
%  8. GRAFİKLER
% =========================================================================

% ---- Grafik ortak ayarları ----
fntSz = 11;
lw_model = 2.5;
lw_ref   = 1.5;
col_test  = [0.65 0.65 0.65];
col_model = [0.85 0.15 0.10];
col_drain = [0.10 0.45 0.75];

% =========================================================================
%  GRAFİK 1: İç Kaçak Debisi — Model vs Test (Eryilmaz & Wilson tarzı)
%            X: Akım (mA)   Y: Kaçak Debi (l/dk)
% =========================================================================
fig1 = figure('Name','Iç Kaçak', 'Position',[80 500 780 480]);
plot(I_lk*1e3, Q_lk*m3s2lpm, '.', 'Color', col_test, 'MarkerSize', 3); hold on;
plot(I_sim*1e3, Q_total_model*m3s2lpm, '-', 'Color', col_model, 'LineWidth', lw_model);
plot(I_sim*1e3, repmat(Q_tare*m3s2lpm, size(I_sim)), '--', ...
     'Color', col_drain, 'LineWidth', lw_ref);
yline(Q_leak_typ_cat*m3s2lpm, 'k:', 'LineWidth', lw_ref, ...
      'Label', sprintf('Katalog Tipik (%.1f l/dk)', Q_leak_typ_cat*m3s2lpm), ...
      'LabelHorizontalAlignment','left');
yline(Q_leak_max_cat*m3s2lpm, 'k--', 'LineWidth', lw_ref, ...
      'Label', sprintf('Katalog Maks. (%.1f l/dk)', Q_leak_max_cat*m3s2lpm), ...
      'LabelHorizontalAlignment','left');
legend({'Test Verisi', 'Model – Eryilmaz & Wilson (2000)', ...
        sprintf('Dara Kaçak Q_{tare} = %.2f l/dk', Q_tare*m3s2lpm)}, ...
       'Location','north', 'FontSize', fntSz);
xlabel('Akım (mA)', 'FontSize', fntSz);
ylabel('Kaçak Debi (l/dk)', 'FontSize', fntSz);
title('İç Kaçak Debisi: Model vs Test  |  MOOG 761-H10', 'FontSize', fntSz+1);
xlim([-5 5]); ylim([0 2.5]); grid on; box on;
set(gca, 'FontSize', fntSz);

% =========================================================================
%  GRAFİK 2: Yük Basıncı vs Akım — Test Verisi
%            X: Akım (mA)   Y: Yük Basıncı (bar)
% =========================================================================
fig2 = figure('Name','Basınç Kazancı', 'Position',[880 500 780 480]);
plot(I_pg*1e3, PL_pg*Pa2bar, '.', 'Color', col_test, 'MarkerSize', 2); hold on;
plot(I_sim*1e3, PL_model*Pa2bar, '-', 'Color', col_model, 'LineWidth', lw_model);
yline( Ps*Pa2bar, 'k:', 'LineWidth', lw_ref, ...
      'Label', sprintf('Ps = %.0f bar', Ps*Pa2bar), ...
      'LabelHorizontalAlignment','right');
yline(-Ps*Pa2bar, 'k:', 'LineWidth', lw_ref);
legend({'Test Verisi', 'Model – Eryilmaz & Wilson (2000)'}, ...
       'Location','southeast', 'FontSize', fntSz);
xlabel('Akım (mA)', 'FontSize', fntSz);
ylabel('Yük Basıncı P_L (bar)', 'FontSize', fntSz);
title('Basınç Kazancı: Test vs Model  |  MOOG 761-H10', 'FontSize', fntSz+1);
ylim([-230 230]); grid on; box on;
set(gca, 'FontSize', fntSz);

% =========================================================================
%  GRAFİK 3: Debi Kazancı — Model vs Test
%            X: Akım (mA)   Y: Debi (l/dk)
% =========================================================================
fig3 = figure('Name','Debi Kazancı', 'Position',[80 30 780 440]);
plot(I_fg*1e3, Q_fg*m3s2lpm, '.', 'Color', col_test, 'MarkerSize', 2); hold on;
plot(I_sim*1e3, Q_flow_model*m3s2lpm .* -1, '-', 'Color', col_model, 'LineWidth', lw_model);
yline( Q_rated_cat*m3s2lpm, 'k--', 'LineWidth', lw_ref, ...
      'Label', sprintf('Katalog Q_{nom} = %.0f l/dk @ 35 bar', Q_rated_cat*m3s2lpm), ...
      'LabelHorizontalAlignment','right');
yline(-Q_rated_cat*m3s2lpm, 'k--', 'LineWidth', lw_ref);
legend({'Test Verisi', sprintf('Model: Q = K·I·\\surdΔP  (ΔP = %.0f bar)', dP_flowtest*Pa2bar)}, ...
       'Location','northwest', 'FontSize', fntSz);
xlabel('Akım (mA)', 'FontSize', fntSz);
ylabel('Debi (l/dk)', 'FontSize', fntSz);
title('Debi Kazancı: Model vs Test  |  MOOG 761-H10', 'FontSize', fntSz+1);
grid on; box on;
set(gca, 'FontSize', fntSz);

% =========================================================================
%  GRAFİK 4: Dara Kaçak Debisi vs Besleme Basıncı — Doğrulama
%            Q_drain = K_drain * sqrt(Ps)
% =========================================================================
fig4 = figure('Name','Dara Kaçak', 'Position',[880 30 780 440]);
plot(Ps_sweep/bar2Pa, Q_drain_sweep*m3s2lpm, '-', ...
     'Color', col_drain, 'LineWidth', lw_model); hold on;

% Katalog bandı (210 bar min–maks)
fill([208 212 212 208], ...
     [Q_drain_cat_min*m3s2lpm  Q_drain_cat_min*m3s2lpm ...
      Q_drain_cat_max_val*m3s2lpm  Q_drain_cat_max_val*m3s2lpm], ...
     [0.9 0.9 0.9], 'EdgeColor','none', 'FaceAlpha', 0.5);

% Test ölçüm noktası
plot(Ps/bar2Pa, Q_tare*m3s2lpm, 'ro', 'MarkerSize', 10, ...
     'LineWidth', 2, 'MarkerFaceColor', [1 0.7 0.7]);

% Katalog merkez noktası (orta değer)
Q_cat_mid = (Q_drain_cat_min + Q_drain_cat_max_val)/2;
plot(Ps_cat/bar2Pa, Q_cat_mid*m3s2lpm, 'ks', 'MarkerSize', 10, ...
     'LineWidth', 2, 'MarkerFaceColor', [0.9 0.9 0.9]);

xline(Ps/bar2Pa,  ':', 'Color', [0.6 0.6 0.6], 'LineWidth', 1);
xline(Ps_cat/bar2Pa, ':', 'Color', [0.6 0.6 0.6], 'LineWidth', 1);

legend({sprintf('Model: Q_{drain} = K_{drain}·\\surd(P_s)'), ...
        sprintf('Katalog bandı @ 210 bar  (%.2f–%.2f l/dk)', ...
                Q_drain_cat_min*m3s2lpm, Q_drain_cat_max_val*m3s2lpm), ...
        sprintf('Test noktası @ %.0f bar = %.3f l/dk', Ps/bar2Pa, Q_tare*m3s2lpm), ...
        sprintf('Katalog ort. @ 210 bar = %.3f l/dk', Q_cat_mid*m3s2lpm)}, ...
       'Location','northwest', 'FontSize', fntSz);
xlabel('Besleme Basıncı P_s (bar)', 'FontSize', fntSz);
ylabel('Dara Kaçak Debisi (l/dk)', 'FontSize', fntSz);
title('Dara Kaçak (P→T) Doğrulaması: Q_{drain} = K_{drain}·\surd(P_s)  |  MOOG 761-H10', ...
      'FontSize', fntSz+1);
xlim([0 350]); ylim([0 1.5]); grid on; box on;
set(gca, 'FontSize', fntSz);

%% ========================================================================
%  9. ÖZET TABLO
% =========================================================================
fprintf('============================================\n');
fprintf('  Katalog vs Test vs Model Karşılaştırması\n');
fprintf('============================================\n');
fprintf('  %-30s %10s %10s %10s\n', 'Parametre', 'Katalog', 'Test', 'Model');
fprintf('  %s\n', repmat('-',1,64));
% Null noktasındaki kaçak
[~, idx_null_test]  = min(abs(I_lk));
[~, idx_null_model] = min(abs(I_sim));
Q_null_test  = Q_lk(idx_null_test) * m3s2lpm;
Q_null_model = Q_total_model(idx_null_model) * m3s2lpm;

fprintf('  %-32s %10s %10.2f %10.2f\n', ...
    'Nominal debi (l/dk)', '10.0', max(Q_fg)*m3s2lpm, max(Q_flow_model)*m3s2lpm);
fprintf('  %-32s %10s %10.3f %10.3f\n', ...
    'Maks. iç kaçak (l/dk)', '2.00', max(Q_lk)*m3s2lpm, max(Q_total_model)*m3s2lpm);
fprintf('  %-32s %10s %10.3f %10.3f\n', ...
    'Null kaçak (l/dk)', '1.50', Q_null_test, Q_null_model);
fprintf('  %-32s %8s   %10.3f %10.3f\n', ...
    'Pilot/dara debi (l/dk)', '0.45-0.80', Q_tare*m3s2lpm, Q_drain_at_cat*m3s2lpm);
fprintf('============================================\n');

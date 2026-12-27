% V1_STATIK_TEST  Valfin tezgâh ölçümlerinden K, x0 ve k'yi bulur.
%
% NEDEN GEREKLİ?
%   Valf modelinin (Eryilmaz ve Wilson, 2000) üç temel sayısı vardır:
%     K  : debi kazancı            (akım başına ne kadar debi geçer)
%     x0 : sıfırdaki eşdeğer açıklık (valf kapalıyken ne kadar kaçırır)
%     k  : kaçağın azalma katsayısı (valf açıldıkça kapanan kenardaki kaçak ne hızla biter)
%   Bu betik her birini ayrı bir tezgâh testinden, tek formülle hesaplar.
%   Bulunan değerler son değer değildir; 3. aşamadaki aramanın başlangıcıdır.
%
% ADIMLAR
%   1) Test koşulları ve veri
%   2) Debi kazancı testi   -> K
%   3) İç kaçak testi       -> x0
%   4) Basınç kazancı testi -> k
%   5) Model eğrileri ve ölçümle fark
%   6) Kayıt,  7) Grafik
%
% Girdi : veri/ham/valf/servoData.mat (MOOG G761, seri no 5329)
% Çıktı : sonuclar/valf_statik.mat ve sonuclar/valf_statik.png
% Yöntem, sizin servoValfModeli.m dosyanızdaki yöntemdir (kopyası tarihce/betikler içinde).

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% 1) TEST KOŞULLARI VE VERİ
% Birim çevirme çarpanları
lpm = 1/60e3;                                              % L/dk -> m^3/s
psi = 6894.757;                                            % psi  -> Pa
bar = 1e5;                                                 % bar  -> Pa

Ps  = 2980*psi;                                            % [Pa] besleme basıncı (kaçak ve basınç kazancı testleri)
Pr  = 0;                                                   % [Pa] dönüş basıncı
dP  = 1032*psi;                                            % [Pa] debi kazancı testinde valf üzerindeki toplam basınç düşümü
anmaAkimi = 25e-3;                                         % [A]  %100 komuttaki akım (seri bobin)

olcum = load(fullfile(Y.ham, 'valf', 'servoData.mat'));    % üç testin ölçümleri

%% 2) K: DEBİ KAZANCI TESTİ
% Yüksüz debi:  q = K*i*sqrt(dP/2)
% Anma akımındaki en büyük debi bilindiğine göre K buradan çekilir.
enBuyukDebi = max(abs(olcum.flowGainFlow_lpm))*lpm;        % [m^3/s]
K = sqrt(2)*enBuyukDebi/(sqrt(dP)*anmaAkimi);              % [m^3/(s A Pa^0.5)]

%% 3) x0: İÇ KAÇAK TESTİ
% Kaçak, akım sıfırken en büyüktür:  Qs(0) = sqrt(2)*K*x0*sqrt(Ps-Pr)
% Ölçülen kaçağın içinde pilot kademesinin sabit debisi de vardır; önce o çıkarılır.
Qpilot = 0.64*lpm;                                         % [m^3/s] büyük akımda kalan debi (eğriden okundu)
Kdara  = Qpilot/sqrt(Ps-Pr);                               % [m^3/(s Pa^0.5)] pilot debisi katsayısı

Qs0 = max(olcum.leakageFlow_filtered_lpm)*lpm - Qpilot;    % [m^3/s] sıfırdaki kenar kaçağı
x0  = Qs0/(sqrt(2)*K*sqrt(Ps-Pr));                         % [A] kaçağın eşdeğer açıklığı (akım cinsinden)

%% 4) k: BASINÇ KAZANCI TESTİ
% Yük hattı kapalıyken i = x0 akımında yük basıncı PLx okunur. Modelden:
%   k = 0.5*sqrt((Ps-Pr+PLx)/(Ps-Pr-PLx)) - 1
k_hesapla = @(PL) 0.5*sqrt((Ps-Pr+PL)./(Ps-Pr-PL)) - 1;    % PL [Pa] -> k [-]

PLx = 193*bar;                                             % [Pa] eğriden ELLE okunan değer (servoValfModeli.m)
k   = k_hesapla(PLx);                                      % [-]

% Bu okuma ne kadar kesin? |i| = x0 civarındaki bütün ölçümlere bakılır.
akimToleransi = 0.02e-3;                                   % [A]
yakin = abs(abs(olcum.pressureGainCurrent_A) - x0) < akimToleransi;
PLyakin  = sort(abs(olcum.pressureGainPressure_bar(yakin)*bar))/bar;   % [bar]
PLortanca = median(PLyakin);
PLalt     = quantile(PLyakin, .25);                        % ölçümlerin %25'i bunun altında
PLust     = quantile(PLyakin, .75);                        % ölçümlerin %25'i bunun üstünde

%% 5) MODEL EĞRİLERİ VE FARK
% Açılan ve kapanan kenarın açıklık oranının karesi
oran = @(i) (1+abs(i)/x0).^2 .* (1+k*abs(i)/x0).^2;

modelKacak  = @(i) 2*K*sqrt(Ps-Pr)*(x0+abs(i))./sqrt(1+oran(i)) + Qpilot;   % [m^3/s] toplam kaçak
modelBasinc = @(i) (oran(i)-1)./(oran(i)+1)*(Ps-Pr).*sign(i);               % [Pa]    yük basıncı

kacakFarki = rms(modelKacak(olcum.leakageCurrent_filtered_A) ...
                 - olcum.leakageFlow_filtered_lpm*lpm)/lpm;                 % [L/dk]

fprintf('K   = %.4g m^3/(s A Pa^0.5)\n', K);
fprintf('x0  = %.4f mA\n', 1e3*x0);
fprintf('k   = %.3f\n', k);
fprintf('Kdara = %.4g m^3/(s Pa^0.5)\n', Kdara);
fprintf('Kaçak eğrisinde RMS fark: %.3f L/dk (sıfırdaki toplam kaçak %.2f L/dk)\n', ...
        kacakFarki, max(olcum.leakageFlow_filtered_lpm));
fprintf('k ne kadar kesin? |i|=x0 civarında ölçülen |PL| ortancası %.0f, çeyrekler %.0f-%.0f bar', ...
        PLortanca, PLalt, PLust);
fprintf(' -> k = %.2f (%.2f-%.2f)\n', ...
        k_hesapla(PLortanca*bar), k_hesapla(PLalt*bar), k_hesapla(PLust*bar));

%% 6) KAYIT
save(fullfile(Y.sonuc,'valf_statik.mat'), 'K', 'x0', 'k', 'Kdara', 'PLx');   % v2 ve p1 bunu okur

%% 7) GRAFİK: üç test, ölçüm ve model
i = linspace(-25e-3, 25e-3, 4001);                         % [A] model eğrilerinin akım ekseni

% Debinin işareti, akımla birlikte artacak biçimde çevrilir
debi = olcum.flowGainFlow_lpm * sign(sum(olcum.flowGainFlow_lpm.*olcum.flowGainCurrent_A));

sekil = figure('Color','w', 'Position',[100 100 1100 330]);
tiledlayout(1, 3, 'TileSpacing','compact');

nexttile;
plot(1e3*olcum.flowGainCurrent_A, debi, 'k.', 'MarkerSize',2);
hold on; grid minor;
plot(1e3*i, K*i*sqrt(dP/2)/lpm, 'b');
xlabel('i (mA)'); ylabel('debi (L/dk)');
title('Debi kazancı -> K');

nexttile;
plot(1e3*olcum.leakageCurrent_filtered_A, olcum.leakageFlow_filtered_lpm, 'k.', 'MarkerSize',2);
hold on; grid minor;
plot(1e3*i, modelKacak(i)/lpm, 'b');
xlim([-5 5]);
xlabel('i (mA)'); ylabel('kaçak (L/dk)');
title('İç kaçak -> x_0');

nexttile;
plot(1e3*olcum.pressureGainCurrent_A, olcum.pressureGainPressure_bar, 'k.', 'MarkerSize',2);
hold on; grid minor;
plot(1e3*i, modelBasinc(i)/bar, 'b');
xlim([-3 3]);
xlabel('i (mA)'); ylabel('P_L (bar)');
title('Basınç kazancı -> k');
legend('ölçüm', 'model', 'Location','southeast');

exportgraphics(sekil, fullfile(Y.sonuc,'valf_statik.png'), 'Resolution',150);

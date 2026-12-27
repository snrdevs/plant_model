% N5_SIMULINK_HAZIRLA  Nihai modeli Simulink'te Run tuşuna hazırlar.
%
% KULLANIM
%   1) Aşağıdaki SEÇİMLER bölümünü düzenleyip bu dosyayı çalıştırın
%   2) Açılan modelde Run'a basın
%   3) n6_simulink_karsilastir.m dosyasını çalıştırın
%
% Üç adımı ARA VERMEDEN yapın: öbür betikler workspace'teki K, k gibi model
% değişkenlerini değiştirir. Seçim değiştirirseniz 1. adımdan yeniden başlayın.

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% SEÇİMLER (yalnız bu bölümü değiştirin)
test    = 'sinus_1Hz';                                     % veri/kayitlar içindeki kaydın adı (tamamı README.md'de)
sure    = 30;                                              % [s] en uzun benzetim süresi
kaynak  = 'referans';                                      % 'referans': makaledeki, 'yeni': sizin p2 sonucunuz

Kp_elle = [];                                              % [%/m]     boş: testteki değer
Ki_elle = [];                                              % [%/(m s)] boş: testteki değer
F_elle  = 0;                                               % [N] sabit dış kuvvet; pozitif değer +x hareketine karşı koyar

r_elle  = [];                                              % [m] kendi referansınız; boş: testteki referans
                                                           %     örnek: @(t) 0.010*(1-cos(2*pi*t))

p_n5 = nihai_parametreler(kaynak);                         % 34 plant parametresi
% p_n5(par_no('Vd')) = 6e-5;                               % ÖRNEK: tek bir parametreyi denemek için baştaki % işaretini silin

%% 1) TEST KAYDI
D_n5 = kayit_al(test, sure);
D_n5.kendi_ref = ~isempty(r_elle);                         % kendi referansınızda ölçümle karşılaştırma yapılamaz

if D_n5.kendi_ref
    zaman  = D_n5.t - D_n5.t(1);                           % [s]
    D_n5.r = r_elle(zaman).*ones(size(zaman));             % ones: sabit referans da vektör olsun

    % Piston, referansın ilk noktasından durağan başlar
    D_n5.s0(1) = D_n5.r(1);                                % konum
    D_n5.s0(2) = 0;                                        % hız
    D_n5.x(:)  = D_n5.r(1);
end

%% 2) ELLE VERİLEN KAZANÇLAR
if ~isempty(Kp_elle)
    D_n5.Kp = Kp_elle;
end
if ~isempty(Ki_elle)
    D_n5.Ki = Ki_elle;
end

strokSiniri = 0.095;                                       % [m] modelde mekanik dayama yok
if max(abs(D_n5.r)) > strokSiniri
    error('Referans +-95 mm strok sınırının dışında.');
end

%% 3) MODELİN DEĞİŞKENLERİNİ WORKSPACE'E YAZ
V = simulink_degiskenleri(D_n5, p_n5);
V.F_dis = F_elle;

degiskenAdlari = fieldnames(V);
for i = 1:numel(degiskenAdlari)
    assignin('base', degiskenAdlari{i}, V.(degiskenAdlari{i}));
end
clear out                                                  % eski sonuç yeni testle karışmasın

%% 4) MODELİ AÇ
araKlasor = fullfile(tempdir, 'plant_tanimlama_slcache');  % Simulink'in ara dosyaları
if ~exist(araKlasor, 'dir')
    mkdir(araKlasor);
end
Simulink.fileGenControl('set', 'CacheFolder',araKlasor, 'CodeGenFolder',araKlasor);
open_system('plantModel_nihai');

fprintf('Hazır: %s, Kp %g, Ki %g, %.1f s.\n', test, D_n5.Kp, D_n5.Ki, V.t_son);
fprintf('Simulink''te Run tuşuna basın, sonra n6_simulink_karsilastir.m\n');

% N4_PARCA_CIKARMA  Modelin her parçası gerçekten gerekli mi?
%
% FİKİR
%   Parçalar birer birer çıkarılır ve ölçümle farkın ne kadar büyüdüğüne bakılır.
%   Fark büyümüyorsa o parça gereksizdir. Öbür parametreler yeniden aranmaz.
%
% Çıktı : sonuclar/parca_cikarma.csv

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları

%% SEÇİM
kaynak = 'referans';                                       % 'referans': makaledeki, 'yeni': p2'nin sonucu
p = nihai_parametreler(kaynak);

%% 1) DENENECEK MODELLER
% Her model, tam modelin bir parçası değiştirilmiş halidir. Satır: {ad, parametreler}
modeller = {'tam model', p};

q = p;
q(par_no({'a1','a2'})) = 0;
modeller(end+1,:) = {'büyük açıklık sapması yok', q};

q = p;
q(par_no('g0')) = 1;
modeller(end+1,:) = {'sıfır civarı kazanç azalması yok', q};

q = p;
q(par_no('wv')) = 6000;                                    % [rad/s] çok hızlı valf
q(par_no('Td')) = 0;                                       % [s]     ölü zaman yok
modeller(end+1,:) = {'valf gecikmesi yok', q};

q = p;
q(par_no('Vd')) = 1.53e-5;                                 % [m^3]
modeller(end+1,:) = {'katalog ölü hacmi (15.3 cm3)', q};

% Statik sürtünme: benzetimde durumsuz yasa yoktur; çok sert yay ve anlık filmle
% ona çok yakın bir davranış elde edilir. Değerler s2'nin 1. yasasının referansıdır.
ref = load(fullfile(Y.ref,'surtunme_v5.mat'));
pStatik = ref.P{1};
q = p;
q(par_no({'Fc+','Fc-','Fs+','Fs-','vs+','vs-','b+','b-','delta'})) = pStatik(1:9);
q(par_no('k0'))  = 3e7;                                    % [N/m] sert yay
q(par_no('tup')) = 1e-5;                                   % [s]   anlık film
q(par_no('tdn')) = 1e-5;                                   % [s]
modeller(end+1,:) = {'statik sürtünme', q};

q = p;
q(par_no('CT')) = 1.14e-12;                                % [m^3/(s Pa)] basamak ağırlığı düşükken bulunan değer
modeller(end+1,:) = {'piston sızıntısı 1.14e-12 (ilk deneme)', q};

%% 2) HER MODELİ 27 TESTTE KOŞ
testAdlari = test_listesi;
testSayisi = numel(testAdlari);

kayitlar = cell(1, testSayisi);                            % kayıtlar bir kez yüklenir
for j = 1:testSayisi
    kayitlar{j} = kayit_al(testAdlari{j}, 60);             % uzun kayıtların ilk 60 s'si
end

yavasTestler    = 1:12;                                    % sinüs ve üçgenler
buyukBasamaklar = 19:26;                                   % 80-160 mm basamaklar
basamak10mm     = 27;

modelSayisi = size(modeller,1);
ozet = zeros(modelSayisi, 9);

for m = 1:modelSayisi
    fark = zeros(testSayisi, 3);                           % konum [um], hız [mm/s], basınç [bar]
    for j = 1:testSayisi
        R = eksen_kos(kayitlar{j}, modeller{m,2});
        fark(j,:) = [R.ex, R.ev, R.ep];
    end

    ozet(m,1:3) = median(fark(yavasTestler,:));
    ozet(m,4:6) = median(fark(buyukBasamaklar,:));
    ozet(m,7:9) = fark(basamak10mm,:);
end

%% 3) ÇİZELGE
T = array2table(round(ozet,2), 'VariableNames', ...
    {'yavas_um','yavas_mmps','yavas_bar', ...
     'buyukbas_um','buyukbas_mmps','buyukbas_bar', ...
     'bas10_um','bas10_mmps','bas10_bar'});
T = [table(modeller(:,1), 'VariableNames',{'model'}), T];
disp(T);
writetable(T, fullfile(Y.sonuc,'parca_cikarma.csv'));

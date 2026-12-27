% V2_DEBI_HARITASI  Valfin düzenek üzerindeki akım-debi eğrisini bulur.
%
% NEDEN GEREKLİ?
%   v1'deki model, debinin akımla düz bir doğru gibi arttığını varsayar.
%   Bu betik "gerçekte doğrudan sapıyor mu, nerede ve ne kadar?" sorusunu yanıtlar.
%
% FİKİR
%   Piston hareketinden gerçek yük debisi bilinir (A*v + yağın sıkışması).
%   Aynı anda ölçülen basınçlar ve komutla modelin verdiği debi hesaplanır.
%   İkisinin farkı, valfe eklenmesi gereken düzeltmeyi gösterir.
%
% DÜZELTME (makara akımı i -> etkin akım ie)
%   ie = i*(1 - (1-g0)*exp(-(|i|/ic)^n))        sıfır civarında kazanç düşük
%        - a1/(1+exp( (i+i1)/w1))               i < -i1 iken ek açıklık
%        + a2/(1+exp(-(i-i2)/w2))               i > +i2 iken ek açıklık
%
% ADIMLAR
%   1) Kayıtlardan yük debisi hesaplanır
%   2) Düzeltmenin 9 sayısı ve toplam gecikme aranır
%   3) Kayıt,  4) Grafik
%
% Girdi : sonuclar/valf_statik.mat (v1) ve 8 eğitim kaydı
%         (7 sinüs/üçgen + R0 taramasının yükseliş yarısı, 0-150 s)
% Çıktı : sonuclar/valf_harita.mat ve valf_harita.png

%% 0) HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;                                                % klasör yolları
valf = load(fullfile(Y.sonuc,'valf_statik.mat'));          % K, x0, k: v1'in sonucu (burada değişmez)

%% 1) KAYITLARDAN YÜK DEBİSİ
kayitAdlari = {'ucgen_10mmps', 'ucgen_20mmps', 'ucgen_50mmps', 'ucgen_30mmps', ...
               'sinus_0p2Hz', 'sinus_0p5Hz', 'sinus_1p5Hz', 'tarama_R0'};

A  = 2.0106e-4;                                            % [m^2] piston etkin alanı
BE = 1.6e9;                                                % [Pa]  yağın hacim modülü
V0 = A*0.09508 + 5e-5;                                     % [m^3] ortadaki oda hacmi (yaklaşık; düşük frekansta etkisi küçük)
Ts = 1e-3;                                                 % [s]   kayıt aralığı
enUzunSure = 150;                                          % [s]   R0'ın 160 s sonrası sınama için ayrılmıştır

[b, a] = butter(2, 15/500);                                % 15 Hz alçak geçiren süzgeç
suz = @(z) filtfilt(b, a, z);                              % filtfilt: gecikme eklemez

kayitlar = struct([]);
for j = 1:numel(kayitAdlari)
    D  = kayit_al(kayitAdlari{j}, enUzunSure);
    v  = suz(gradient(D.x, Ts));                           % [m/s] hız
    pL = suz(D.pA - D.pB);                                 % [Pa]  yük basıncı

    kayitlar(j).q  = A*v + V0/(2*BE)*gradient(pL, Ts);     % [m^3/s] ölçülen yük debisi
    kayitlar(j).u  = D.u;                                  % [%]  komut
    kayitlar(j).u0 = D.u_bias;                             % [%]  valfin sıfır kayması
    kayitlar(j).ps = D.ps;                                 % [Pa] besleme
    kayitlar(j).pr = D.pr;                                 % [Pa] dönüş
    kayitlar(j).pA = D.pA;                                 % [Pa] A odası
    kayitlar(j).pB = D.pB;                                 % [Pa] B odası

    % Değerlendirilen örnekler: 10 ms'de bir; kayıt uçları alınmaz
    m = false(size(D.t));
    m(501:10:end-200) = true;
    kayitlar(j).m = m;
end

%% 2) DÜZELTMEYİ BUL (en küçük kareler araması)
% Arama, büyüklükleri birbirine yakın sayılarla daha iyi çalışır. Bu yüzden
% akımlar mA, gecikme ms olarak aranır; "olcek" SI birimine çevirir.
% T: komuttan debiye toplam gecikme [s]
%             g0   ic    n   a1    i1    w1    a2    i2    w2    T
olcek     = [ 1    1e-3  1   1e-3  1e-3  1e-3  1e-3  1e-3  1e-3  1e-3 ];
baslangic = [ .6   2     1   .5    6     .5    .5    9     2     2.5  ];
altSinir  = [ 0    .1    .4  0     2     .03   0     3     .4    0    ];
ustSinir  = [ 1.5  5     4   2     20    2     2     14    5     6    ];

farkFonksiyonu = @(y) debi_farki(y.*olcek, kayitlar, valf, suz);
ayar = optimoptions('lsqnonlin', 'Display','iter-detailed');
bulunan = lsqnonlin(farkFonksiyonu, baslangic, altSinir, ustSinir, ayar);

d = bulunan.*olcek;                                        % SI birimine dön

% Adlandır
g0 = d(1);                                                 % [-] sıfırdaki bağıl kazanç
ic = d(2);                                                 % [A] sıfır bölgesinin genişliği
n  = d(3);                                                 % [-] geçişin üssü
a1 = d(4);   i1 = d(5);   w1 = d(6);                       % [A] negatif sapma: büyüklük, akım, geçiş genişliği
a2 = d(7);   i2 = d(8);   w2 = d(9);                       % [A] pozitif sapma: büyüklük, akım, geçiş genişliği
T  = d(10);                                                % [s] gecikme

% Düzeltme işe yaradı mı? Aynı gecikmeyle düzeltmesiz (g0 = 1, a1 = a2 = 0) modelle karşılaştır.
duzeltmesiz = [1 1e-3 1 0 6e-3 1e-3 0 9e-3 1e-3 T];
farkSiz = debi_farki(duzeltmesiz, kayitlar, valf, suz);
farkLi  = debi_farki(d, kayitlar, valf, suz);

fprintf('g0 %.3f  ic %.2f mA  n %.2f | a1 %.2f  i1 %.2f  w1 %.2f mA | a2 %.2f  i2 %.2f  w2 %.2f mA | gecikme %.2f ms\n', ...
        g0, 1e3*ic, n, 1e3*[a1 i1 w1 a2 i2 w2 T]);
fprintf('Debi farkı RMS (akım eşdeğeri): düzeltmesiz %.4f mA, düzeltmeli %.4f mA\n', ...
        norm(farkSiz), norm(farkLi));

%% 3) KAYIT
save(fullfile(Y.sonuc,'valf_harita.mat'), ...
     'g0','ic','n','a1','i1','w1','a2','i2','w2','T');     % p1 bunu okur

%% 4) GRAFİK: ölçülen debinin düz modelden sapması (R0 taraması)
D = kayitlar(end);
[qDuz, akim] = model_debisi(duzeltmesiz, D, valf, suz);    % düz model
qDuzeltilmis = model_debisi(d, D, valf, suz);              % düzeltmeli model

% Debi farkını akım farkına çevirmek için o andaki debi kazancı
kenarDusumu = max(suz(D.ps-D.pr) - sign(D.q).*suz(D.pA-D.pB), 1e5)/2;   % [Pa]
debiKazanci = valf.K*sqrt(kenarDusumu);                    % [m^3/(s A)]

% Örnekler akıma göre gruplanır, her gruptan ortanca alınır
akimMerkezi    = -11.5:.25:11.5;                           % [mA] grup merkezleri
yariGenislik   = .125;                                     % [mA]
enAzOrnek      = 15;
sapmaOlcum = nan(size(akimMerkezi));                       % [mA]
sapmaModel = nan(size(akimMerkezi));                       % [mA]

for c = 1:numel(akimMerkezi)
    w = D.m & abs(1e3*akim - akimMerkezi(c)) < yariGenislik;
    if nnz(w) > enAzOrnek
        sapmaOlcum(c) = 1e3*median((D.q(w)          - qDuz(w))./debiKazanci(w));
        sapmaModel(c) = 1e3*median((qDuzeltilmis(w) - qDuz(w))./debiKazanci(w));
    end
end

sekil = figure('Color','w', 'Position',[100 100 700 380]);
plot(akimMerkezi, sapmaOlcum, 'ko', 'MarkerSize',4);
hold on; grid on;
plot(akimMerkezi, sapmaModel, 'b', 'LineWidth',1.3);
xlabel('makara akımı i (mA)');
ylabel('statik modelden sapma (mA)');
legend('ölçüm', 'eklenen düzeltme', 'Location','northwest');
title('R0 taraması, yükseliş yarısı');
exportgraphics(sekil, fullfile(Y.sonuc,'valf_harita.png'), 'Resolution',150);

%% YARDIMCI FONKSİYONLAR

function r = debi_farki(d, kayitlar, valf, suz)
% Bütün kayıtlarda ölçülen ve modellenen debinin farkı, akım eşdeğeri [mA].
% Kayıtlar eşit ağırlıktadır; r'*r = ortalama kare fark.
kayitSayisi = numel(kayitlar);
debiKazanci = valf.K*sqrt(1e7);                            % [m^3/(s A)] kenar başına 100 bar düşümde
r = cell(kayitSayisi, 1);

for j = 1:kayitSayisi
    D = kayitlar(j);
    q = model_debisi(d, D, valf, suz);
    fark = 1e3*(D.q(D.m) - q(D.m))/debiKazanci;            % [mA]
    r{j} = fark/sqrt(nnz(D.m)*kayitSayisi);
end
r = cell2mat(r);
end


function [q, akim] = model_debisi(d, D, valf, suz)
% Verilen düzeltmeyle modelin yük debisi q [m^3/s] ve makara akımı [A].
g0 = d(1);  ic = d(2);  n  = d(3);
a1 = d(4);  i1 = d(5);  w1 = d(6);
a2 = d(7);  i2 = d(8);  w2 = d(9);
T  = d(10);

% Geciken komuttan makara akımı (%1 komut = 0,25 mA)
t = (0:numel(D.u)-1)'*1e-3;                                % [s]
gecikenKomut = interp1(t, D.u, max(0, t-T));               % [%]
i = 2.5e-4*(gecikenKomut - D.u0);                          % [A]

% Etkin akım: düzeltmenin uygulanması
ie = i.*(1 - (1-g0)*exp(-(abs(i)/ic).^n)) ...
     - a1./(1+exp((i+i1)/w1)) ...
     + a2./(1+exp(-(i-i2)/w2));                            % [A]

% Kenarların eşdeğer açıklığı [A]
acilan   = valf.x0 + abs(ie);
kapanan  = valf.x0^2./(valf.x0 + valf.k*abs(ie));
arti     = ie >= 0;                                        % + akımda besleme->A ve B->dönüş açılır
beslemeA = acilan.*arti + kapanan.*~arti;                  % besleme -> A kenarı
donusA   = kapanan.*arti + acilan.*~arti;                  % A -> dönüş kenarı
beslemeB = donusA;                                         % B odasında kenarlar yer değiştirir
donusB   = beslemeA;

% Debiler
kok = @(z) sqrt(max(0,z));                                 % ters basınç düşümü sıfır sayılır
Q1 = valf.K*(kok(D.ps-D.pA).*beslemeA - kok(D.pA-D.pr).*donusA);   % [m^3/s] A odasına giren
Q2 = valf.K*(kok(D.ps-D.pB).*beslemeB - kok(D.pB-D.pr).*donusB);   % [m^3/s] B odasına giren

% Ölçümle aynı süzgeçten geçir
q    = suz((Q1-Q2)/2);
akim = suz(i);
end

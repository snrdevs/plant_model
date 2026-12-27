function [TR, ad] = egitim_kayitlari(basamak_agirlik)
% EGITIM_KAYITLARI  Valf ve yağ parametrelerinin arandığı 14 kaydı yükler.
%
% Sınama için ayrılan kayıtlar burada YOKTUR.
%
% Girdi : basamak_agirlik  basamakların maliyetteki ağırlığı. Basamakta "bir birim hata"
%                          150 um, 20 mm/s ve 60 N'un bu sayıya bölümüdür (artik_hesapla.m)
% Çıktı : TR  kayıtların hücre dizisi
%         ad  kayıtların kısa adları

%% 1-7: YAVAŞ VE ORTA HIZLI TESTLER (ilk 9 s)
yavasAdlar = {'ucgen_10mmps', 'ucgen_20mmps', 'ucgen_50mmps', 'ucgen_30mmps', ...
              'sinus_0p2Hz', 'sinus_0p5Hz', 'sinus_1p5Hz'};
TR = cell(1, 14);
for j = 1:7
    TR{j} = kayit_al(yavasAdlar{j}, 9);
end

%% 8-10: FREKANS TARAMASININ YÜKSELİŞ YARISINDAN ÜÇ PENCERE
%                     kayıt       son  baş [s]
TR{8}  = kayit_al('tarama_R0',  72,  66);
TR{9}  = kayit_al('tarama_R0', 101,  97);
TR{10} = kayit_al('tarama_R0', 141, 138);
taramaAdlari = {'R0 66-72 s', 'R0 97-101 s', 'R0 138-141 s'};

%% 11-14: DÖRT ADET 40 mm BASAMAK
basamakAdlari = {'basamak_P_01_arti_40mm', 'basamak_P_02_eksi_40mm', ...
                 'basamak_P_03_eksi_40mm', 'basamak_P_04_arti_40mm'};
for j = 1:4
    TR{10+j} = kayit_al(basamakAdlari{j});
    TR{10+j}.agirlik = basamak_agirlik;
end

ad = [yavasAdlar, taramaAdlari, basamakAdlari];
end

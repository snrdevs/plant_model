function [ad, rol, uzun] = test_listesi()
% TEST_LISTESI  Model ile karşılaştırılan 27 kayıt.
%
% Çıktı : ad    kayıt adları
%         rol   'egitim'   tanımlamada kullanıldı
%               'ayrilmis' yalnız sonunda karşılaştırılır
%         uzun  300 s'ye yakın iki kaydın sıra numarası (tarama ve geniş bant)

ad = { ...
    'ucgen_10mmps', ...               %  1  eğitim
    'ucgen_20mmps', ...               %  2  eğitim
    'ucgen_50mmps', ...               %  3  eğitim
    'ucgen_30mmps', ...               %  4  eğitim
    'sinus_0p2Hz', ...                %  5  eğitim
    'sinus_0p5Hz', ...                %  6  eğitim
    'sinus_1p5Hz', ...                %  7  eğitim
    'ucgen_40mmps', ...               %  8  ayrılmış
    'ucgen_60mmps_1', ...             %  9  ayrılmış
    'ucgen_60mmps_2', ...             % 10  ayrılmış
    'sinus_1Hz', ...                  % 11  ayrılmış
    'sinus_2Hz', ...                  % 12  ayrılmış
    'tarama_R0', ...                  % 13  ayrılmış (160 s sonrası)
    'genisbant_BB', ...               % 14  ayrılmış
    'basamak_P_01_arti_40mm', ...     % 15  eğitim
    'basamak_P_02_eksi_40mm', ...     % 16  eğitim
    'basamak_P_03_eksi_40mm', ...     % 17  eğitim
    'basamak_P_04_arti_40mm', ...     % 18  eğitim
    'basamak_P_05_arti_80mm', ...     % 19  ayrılmış
    'basamak_P_06_eksi_80mm', ...     % 20  ayrılmış
    'basamak_P_07_eksi_80mm', ...     % 21  ayrılmış
    'basamak_P_08_arti_80mm', ...     % 22  ayrılmış
    'basamak_P_09_eksi_80mm', ...     % 23  ayrılmış
    'basamak_P_10_arti_160mm', ...    % 24  ayrılmış
    'basamak_P_11_eksi_160mm', ...    % 25  ayrılmış
    'basamak_P_12_arti_80mm', ...     % 26  ayrılmış
    'basamak_PI_10mm'};               % 27  ayrılmış

egitimNo = [1:7, 15:18];
rol = repmat({'ayrilmis'}, 1, numel(ad));
rol(egitimNo) = {'egitim'};

uzun = [13 14];
end

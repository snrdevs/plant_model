function r = artik_hesapla(p, TR)
% ARTIK_HESAPLA  Model ile ölçüm arasındaki farkları tek bir sütunda toplar.
%
% Aramanın küçülttüğü maliyet:  J = r'*r
%
% Her kayıt için dört fark alınır: konum, hız, hidrolik kuvvet, ortalama oda basıncı.
% Birimleri farklı olduğu için her fark kendi ölçeğine bölünür. Ölçek, "bir birim
% hata" sayılan farktır: küçük ölçek = o sinyale daha çok önem.
%
% Girdi : p   34 plant parametresi (par_adlari.m)
%         TR  kayıtların hücre dizisi (kayit_al çıktıları)
% Çıktı : r   ölçekli farklar (birimsiz sütun)

kayitSayisi = numel(TR);
r = cell(kayitSayisi, 1);
ustSinir = 1e2;                                            % tek bir farkın alabileceği en büyük değer

for j = 1:kayitSayisi
    D = TR{j};                                             % ölçüm
    R = eksen_kos(D, p);                                   % benzetim
    w = R.w;                                               % değerlendirilen örnekler

    % --- Ölçekler
    if strcmp(D.tur, 'basamak')
        olcek_x = 150e-6 / D.agirlik;                      % [m]   ağırlık arttıkça ölçek daralır,
        olcek_v = 20e-3  / D.agirlik;                      % [m/s] yani basamağın önemi artar
        olcek_F = 60     / D.agirlik;                      % [N]
    else
        % İzleme hatası büyük olan testlerde konum ve hız ölçeği gevşetilir
        gevsetme = 1 + rms(D.r(w)-D.x(w))/1.5e-3;
        olcek_x = 20e-6 * gevsetme;                        % [m]
        olcek_v = 1e-3  * gevsetme;                        % [m/s]
        olcek_F = 4;                                       % [N]
    end
    olcek_p = 3e5;                                         % [Pa] ortalama oda basıncı: 3 bar

    % --- Farklar (benzetim - ölçüm)
    fark_x = (R.x(w)-D.x(w)) / olcek_x;
    fark_v = (R.v(w)-D.v(w)) / olcek_v;
    fark_F = (R.F(w)-D.F(w)) / olcek_F;
    fark_p = ((R.pA(w)+R.pB(w)) - (D.pA(w)+D.pB(w))) / 2 / olcek_p;
    fark   = [fark_x; fark_v; fark_F; fark_p];

    % --- Kayıtlar eşit ağırlıkta olsun: uzun kayıt baskın çıkmasın
    fark = fark / sqrt(nnz(w)*kayitSayisi);

    % --- Kötü parametrelerde benzetim taşabilir; arama bozulmasın diye sınırla
    fark(~isfinite(fark)) = ustSinir;
    r{j} = max(-ustSinir, min(ustSinir, fark));
end

r = cell2mat(r);                                           % bütün kayıtlar tek sütunda
end

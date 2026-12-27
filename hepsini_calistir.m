function hepsini_calistir(asama)
% HEPSINI_CALISTIR  Betikleri doğru sırayla koşar.
%
%   hepsini_calistir        1-4. aşamaların hepsi (yaklaşık 5 dakika)
%   hepsini_calistir(3)     yalnız 3. aşama (önceki aşamaların sonucu hazır olmalı)
%
% Belirsizlik betikleri (s3, p3) uzun sürdüğü için burada yoktur; ayrıca çalıştırın.
% DİKKAT: sonuclar/ klasöründeki dosyaların üzerine yazılır.

if nargin < 1
    asama = 1:4;                                           % seçim yoksa hepsi
end

anaKlasor = fileparts(mfilename('fullpath'));

% Her satır bir aşama: {klasör, {sırayla koşulacak betikler}}
asamalar = {
    '1_valf',     {'v1_statik_test', 'v2_debi_haritasi'}
    '2_surtunme', {'s1_ilk_degerler', 's2_tanimlama'}
    '3_plant',    {'p1_baslangic', 'p2_kapali_cevrim_tanimlama'}
    '4_nihai',    {'n1_kontrolcu_tanimlama', 'n2_cozum_dogrulama', ...
                   'n3_test_uyumu', 'n4_parca_cikarma'}
    };

for a = asama
    klasor   = asamalar{a,1};
    betikler = asamalar{a,2};

    for i = 1:numel(betikler)
        fprintf('\n===== %s/%s =====\n', klasor, betikler{i});
        baslama = tic;
        betigi_kos(fullfile(anaKlasor, klasor, [betikler{i} '.m']));
        fprintf('(%.0f s)\n', toc(baslama));
    end
end
end


function betigi_kos(dosya)
% Betik bu fonksiyonun içinde koşar. Böylece her betik boş bir çalışma alanıyla
% başlar ve betiklerin değişkenleri birbirine karışmaz.
run(dosya);
end

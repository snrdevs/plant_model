% DERLE  Benzetim fonksiyonlarını MATLAB Coder ile derler (yaklaşık 50 kat hız).
%
% NE ZAMAN GEREKİR?
%   Depoda Windows için derlenmiş haller vardır (*.mexw64). Yalnız eksen_sim.m,
%   surtunme_sim.m ya da surtunme_adim.m dosyasındaki HESABI değiştirirseniz çalıştırın.
%   Çalıştırmazsanız betikler eski derlenmiş hali kullanmayı sürdürür.
%
% Gerekenler: MATLAB Coder ve bir C derleyicisi (mex -setup C)

%% HAZIRLIK
anaKlasor = fileparts(fileparts(mfilename('fullpath')));
addpath(anaKlasor);
Y = baslat;

clear mex                                                  % bellekteki eski derlemeyi bırak
araKlasor  = fullfile(tempdir, 'plant_tanimlama_derleme'); % Coder'ın ara dosyaları
eskiKlasor = cd(fullfile(Y.kok, 'ortak'));                 % derlenmiş dosyalar buraya yazılsın

%% GİRDİ TÜRLERİ
% Coder her girdinin türünü ve boyunu önceden bilmek ister.
sutun = coder.typeof(0, [Inf 1]);                          % boyu değişken sütun vektörü

%% DERLEME
% Kapalı çevrim benzetimi: eksen_sim(r, ps, pr, p, c, s0, na)
girdiler = {sutun, sutun, sutun, zeros(1,34), zeros(1,3), zeros(1,5), 0};
codegen('eksen_sim', '-args', girdiler, '-o', 'eksen_sim_mex', '-d', fullfile(araKlasor,'e'));

% Sürtünme yasası: surtunme_sim(v, p, yasa)
girdiler = {sutun, zeros(1,14), 0};
codegen('surtunme_sim', '-args', girdiler, '-o', 'surtunme_sim_mex', '-d', fullfile(araKlasor,'s'));

cd(eskiKlasor);
disp('Derleme bitti.');

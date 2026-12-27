function S = simulink_oku(out, D)
% SIMULINK_OKU  Simulink sonucunu kayıtla aynı zaman ekseninde okur, farkları hesaplar.
%
% Girdi : out  Simulink'in sonucu (Run ya da sim)
%         D    koşulan test (kayit_al çıktısı)
% Çıktı S (alanları eksen_kos ile aynı):
%   S.x [m], S.v [m/s], S.pA, S.pB [Pa], S.u [%], S.F, S.Ff [N]
%   S.ex [um], S.ev [mm/s], S.ep [bar]   ölçümle RMS farklar

Ts = 1e-3;                                                 % [s] kayıt aralığı
A  = 2.0106e-4;                                            % [m^2] piston etkin alanı
barBasinaN = 20.106;                                       % [N/bar] A*1e5

t = (0:numel(D.t)-1)'*Ts;                                  % [s]
sinyaller = out.logsout;                                   % modelin kaydettiği sinyaller

% Benzetim sonuna kadar koştu mu?
sonAn = sinyaller.getElement('xc_m_sim').Values.Time(end);
if sonAn < t(end)-1e-6
    error('Benzetim erken durdurulmuş; Run tuşuna yeniden basın.');
end

%% 1) SİNYALLERİ OKU
S.t  = D.t;
S.x  = sinyal_oku(sinyaller, 'xc_m_sim', t);

% Basınçlar, ölçüm kanalı gibi 0,5 ms geç okunur
tGec = max(0, t-0.5e-3);
S.pA = sinyal_oku(sinyaller, 'PA_Pa_sim', tGec);
S.pB = sinyal_oku(sinyaller, 'PB_Pa_sim', tGec);

S.u  = sinyal_oku(sinyaller, 'u_ctrl_log', t);
S.Ff = sinyal_oku(sinyaller, 'Ffric_sim', t);
S.F  = A*(S.pA - S.pB);

%% 2) HIZ: denetleyicinin hesabıyla aynı (konum farkı + 100 Hz süzgeç)
[b, a] = butter(4, 100/500);
S.v = filter(b, a, [0; diff(S.x)]/Ts);

%% 3) ÖLÇÜMLE FARK (ilk 0,3 s değerlendirilmez)
w = D.t > 0.3;
S.ex = 1e6*rms(S.x(w)-D.x(w));                             % [um]
S.ev = 1e3*rms(S.v(w)-D.v(w));                             % [mm/s]
S.ep = rms(S.F(w)-D.F(w))/barBasinaN;                      % [bar]
end


function y = sinyal_oku(sinyaller, ad, anlar)
% Adı verilen sinyali istenen anlarda [s] okur (doğrusal ara değer).
kayit = sinyaller.getElement(ad).Values;
y = interp1(kayit.Time, squeeze(kayit.Data), anlar, 'linear', 'extrap');
end

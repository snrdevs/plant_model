function [p,nm] = ax_par()
% Starting parameters = v3 (P_v3.mat) with no delay, no hysteresis
C = cfg(); L = load(fullfile(C.par,'P_v3.mat')); V3 = L.V3; q = V3.PFR;
p = [3.34e-6 .46e-3 .64e-3 56 1445 1 0 6e-3 V3.PNC V3.Vd V3.C_T V3.M q(1:12) q(14) V3.CHF 0 1e-4 0 6e-3 2e-3];
nm = {'K','xS','xR','k','wv','zv','Td','i1','g0','ic','n','Vd','CT','M','Fc+','Fc-','Fs+','Fs-','vs+','vs-','b+','b-','delta','k0','tup','tdn','beta','chf','fhf','a1','w1','a2','i2','w2'};
end

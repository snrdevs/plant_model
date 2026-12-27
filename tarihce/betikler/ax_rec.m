function D = ax_rec(name, Tmax, T0)
% Record + derived signals. v is the logged channel (4th-order 100 Hz Butterworth of dx/dt); vd is the undelayed one.
if nargin<2, Tmax = 30; end
if strcmp(name,'Road'), D = fr_load('C:\_PhD\4_Tez\3_Tests\1_TestData\20260326\txtData\RMC200_all_2.txt'); D.name = name; else, D = rec_load(name); end
n0 = numel(D.t); N = min(n0, round(Tmax*1000)); f = fieldnames(D); for i=1:numel(f), if numel(D.(f{i}))==n0, D.(f{i}) = D.(f{i})(1:N); end, end
D.Ki = 45000; if any(strcmp(name,{'Road','Step_10mm_NoAcc'})), D.Ki = 40000; end; D.Kp = 5000;
A = 2.0106e-4; [b,a] = butter(2,15/500); Fz = @(z) filtfilt(b,a,z); v = Fz(gradient(D.x,1e-3)); pL = Fz(D.pA-D.pB);
q = A*v + (A*.09508+6.4e-5)/3.2e9*gradient(pL,1e-3); y = q./sqrt(max(Fz(D.ps-D.pr)-sign(q).*pL,1e5)/2)/(3.34e-6*2.5e-4);
u = Fz(D.u); mv = abs(v)>3e-3; mv([1:300 end-100:end]) = false;
if nnz(mv)>300, X = [y(mv) sign(y(mv)) gradient(u(mv)) ones(nnz(mv),1)]; b1 = X\u(mv); D.ub = b1(4); else, D.ub = median(u); end
if nargin>2, w = D.t>=T0; n0 = numel(D.t); f = fieldnames(D); for i=1:numel(f), if numel(D.(f{i}))==n0, D.(f{i}) = D.(f{i})(w); end, end, D.t = D.t-D.t(1); end
D.F = A*(D.pA-D.pB); D.s0 = [D.x(1) mean(D.v(1:9)) D.pA(1) D.pB(1) D.u(1)]; D.c = [D.Kp D.Ki D.ub];
end

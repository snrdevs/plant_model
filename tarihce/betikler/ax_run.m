function R = ax_run(D,p)
% Closed-loop simulation of record D and the RMS differences for position, velocity (same RMC filter), hydraulic force
persistent bb aa; if isempty(bb), [bb,aa] = butter(4,100/500); end
[x,v,pA,pB,u,F] = ax_sim_mex(D.xr,D.ps,D.pr,p,D.c,D.s0,0);
R.x = x; R.pA = pA; R.pB = pB; R.u = u; R.F = 2.0106e-4*(pA-pB); R.Ff = F; dx = [v(1); diff(x)/1e-3]; R.v = filter(bb,aa,dx); R.v0 = v;
m = D.t > 0.3; mv = m & abs(movmean(D.v,51))>2e-3; R.m = m; R.mv = mv;
R.ex = 1e6*rms(x(m)-D.x(m)); R.ev = 1e3*rms(R.v(m)-D.v(m)); R.eF = rms(R.F(m)-D.F(m)); R.eFm = rms(R.F(mv)-D.F(mv));
fit = @(y,s) 100*(1-norm(y(m)-s(m))/norm(y(m)-mean(y(m)))); R.fx = fit(D.x,x); R.fv = fit(D.v,R.v); R.fF = fit(D.F,R.F); R.fe = fit(D.xr-D.x,D.xr-x);
R.epm = rms(R.pA(m)+R.pB(m)-D.pA(m)-D.pB(m))/2e5; R.epA = rms(R.pA(m)-D.pA(m))/1e5; R.epB = rms(R.pB(m)-D.pB(m))/1e5; R.epL = R.eF/2.0106e-4/1e5; R.Frms = rms(D.F(mv));
end

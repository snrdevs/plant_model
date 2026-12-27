% C6  Closed-loop output-error fit of the hydraulic part on the TRAINING tests and three windows of the rising half of the R0 sweep (same PI, same reference).
addpath(fileparts(pwd)); C=setup(); addpath(pwd); L=load(fullfile(C.out,'friction_v4.mat')); q=L.P{4};
[p0,pn]=ax_par(); p0([15:26 27 14])=q([1:12 14 13]); if isempty(gcp('nocreate')), parpool('Processes',12); end
clear TR PB V; pctRunOnAll warning('off','all'); for j=1:7, TR{j}=ax_rec(C.train{j},9); end
TR{8}=ax_rec('20260107',72,66); TR{9}=ax_rec('20260107',101,97); TR{10}=ax_rec('20260107',141,138);
sc=[3.34e-6 .5e-3 .5e-3 10 1445 1 1e-3 6e-3 .3 1e-3 1 6e-5 1e-12 4 20 30 60 67 .01 .01 20 20 1 3e6 3e-3 .06 .3 100 10 5e-4 1e-4 5e-4 7e-3 2e-3];
lb=[2.4e-6 .02e-3 .02e-3 0 300 .4 0 2e-3 0 1e-4 .4 5e-6 0 3 0 0 20 20 .002 .002 0 0 .3 3e5 1e-4 1e-3 0 0 1 0 3e-5 0 3e-3 4e-4];
ub=[4.4e-6 2e-3 2e-3 200 3000 2 5.5e-3 2e-2 1 5e-3 4 1.6e-4 5e-12 5.5 60 60 110 110 .1 .1 90 90 2.5 2e7 .05 .5 .95 1500 60 1.5e-3 1.5e-3 2e-3 1.4e-2 5e-3];



L0=load(fullfile(C.out,'fit_c5.mat')); id=[1:13 30:34]; tic; [p4,f]=ax_fit(L0.PB{1},id,sc,lb,ub,TR,12); fprintf('cost %.4f, %.0f s\n',f,toc);
for i=id, fprintf('%s=%.4g ',pn{i},p4(i)); end; fprintf('\n'); save(fullfile(C.out,'P_v4.mat'),'p4','pn','id'); ax_show(p4,[C.all {'Road'}]);
D=ax_rec('20260107',310); R=ax_run(D,p4); for t0=0:40:280, w=D.t>=t0+.5&D.t<t0+20; fprintf('  R0 %d s: ex %.0f of %.0f, ev %.1f eF %.1f\n',t0,1e6*rms(R.x(w)-D.x(w)),1e6*rms(D.xr(w)-D.x(w)),1e3*rms(R.v(w)-D.v(w)),rms(R.F(w)-D.F(w))); end

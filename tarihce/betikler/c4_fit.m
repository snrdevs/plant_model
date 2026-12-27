% C4  Closed-loop output-error fit of the hydraulic part on the TRAINING tests and three windows of the rising half of the R0 sweep (same PI, same reference).
addpath(fileparts(pwd)); C=setup(); addpath(pwd); L=load(fullfile(C.out,'friction_v4.mat')); q=L.P{4};
[p0,pn]=ax_par(); p0([15:26 27 14])=q([1:12 14 13]); if isempty(gcp('nocreate')), parpool('Processes',12); end
clear TR PB V; pctRunOnAll warning('off','all'); for j=1:7, TR{j}=ax_rec(C.train{j},15); end
TR{8}=ax_rec('20260107',75,65); TR{9}=ax_rec('20260107',104,97); TR{10}=ax_rec('20260107',143,138);
sc=[3.34e-6 .5e-3 .5e-3 10 1445 1 1e-3 6e-3 .3 1e-3 1 6e-5 1e-12 4 20 30 60 67 .01 .01 20 20 1 3e6 3e-3 .06 .3 100 10 .05];
lb=[2.4e-6 .02e-3 .02e-3 0 300 .4 0 2e-3 0 1e-4 .4 5e-6 0 3 0 0 20 20 .002 .002 0 0 .3 3e5 1e-4 1e-3 0 0 1 -.1];
ub=[4.4e-6 2e-3 2e-3 200 3000 2 5.5e-3 2e-2 1 5e-3 4 1.6e-4 5e-12 5.5 60 60 110 110 .1 .1 90 90 2.5 2e7 .05 .5 .95 1500 60 .1];


L0=load(fullfile(C.out,'fit_c3.mat')); b=L0.PB{4}; b(8)=6e-3; V={};
V(end+1,:)={'N1 shaping only',b,[1:5 7 9:13]};
b2=b; b2(30)=.04; V(end+1,:)={'N2 +large opening',b2,[1:5 7:13 30]};
V(end+1,:)={'N3 N2+zv',b2,[1:13 30]};
for k=1:size(V,1), id=V{k,3}; best=inf; rng(3); if k==3, V{k,2}=PB{2}; end
 for s=1:3, y=V{k,2}; if s>1, y(id)=min(ub(id),max(lb(id),y(id).*(1+.3*randn(1,numel(id))))); end
  [y,f]=ax_fit(y,id,sc,lb,ub,TR,30); fprintf('%s start %d cost %.4f\n',V{k,1},s,f); if f<best, best=f; PB{k}=y; end, end
 fprintf('== %s %.4f\n',V{k,1},best); for i=id, fprintf('%s=%.4g ',pn{i},PB{k}(i)); end; fprintf('\n'); ax_show(PB{k},[C.all {'Road'}]);
 D=ax_rec('20260107',310); R=ax_run(D,PB{k}); for t0=0:40:280, w=D.t>=t0+.5&D.t<t0+20; fprintf('  R0 %d s: ex %.0f of %.0f, ev %.1f eF %.1f\n',t0,1e6*rms(R.x(w)-D.x(w)),1e6*rms(D.xr(w)-D.x(w)),1e3*rms(R.v(w)-D.v(w)),rms(R.F(w)-D.F(w))); end
 FB(k)=best; save(fullfile(C.out,'fit_c4.mat'),'PB','V','FB'); end

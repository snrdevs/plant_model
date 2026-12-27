% C2  Closed-loop output-error fit of the hydraulic part on the TRAINING tests only (same PI, same reference).
addpath(fileparts(pwd)); C=setup(); addpath(pwd); L=load(fullfile(C.out,'friction_v4.mat')); q=L.P{4};
[p0,pn]=ax_par(); p0([15:26 27 14])=q([1:12 14 13]); if isempty(gcp('nocreate')), parpool('Processes',12); end
clear TR; for j=1:7, TR{j}=ax_rec(C.train{j},15); end
sc=[3.34e-6 .5e-3 .5e-3 10 1445 1 1e-3 .1 .3 1e-3 1 6e-5 1e-12 4 20 30 60 67 .01 .01 20 20 1 3e6 3e-3 .06 .3 100 10 .05];
lb=[2.4e-6 .02e-3 .02e-3 .1 300 .4 0 0 0 1e-4 .4 5e-6 0 3 0 0 20 20 .002 .002 0 0 .3 3e5 1e-4 1e-3 0 0 1 -.1];
ub=[4.4e-6 2e-3 2e-3 200 3000 2 5.5e-3 .6 1 5e-3 4 1.6e-4 5e-12 5.5 60 60 110 110 .1 .1 90 90 2.5 2e7 .05 .5 .95 1500 60 .1];
V={}; base=p0; base(7)=2e-3; base(8)=.05; 
a=base; a(9)=1; a(4)=2; a(28)=50; V(end+1,:)={'noshape',a,[1:8 12 13 28 30]};
a=base; a(4)=2; a(9)=.3; a(28)=50; V(end+1,:)={'shape_k2',a,[1:13 28 30]};
a=base; V(end+1,:)={'shape_k56',a,[1:13 28 30]};
for k=1:size(V,1), id=V{k,3}; best=inf;
 rng(1); X0=cell(1,3); for s=1:3, y=V{k,2}; if s>1, y(id)=y(id).*(1+.4*randn(1,numel(id))); y=min(ub,max(lb,y)); end, X0{s}=y; end
 for s=1:3, [y,f]=ax_fit(X0{s},id,sc,lb,ub,TR,25); fprintf('%s start %d cost %.4f\n',V{k,1},s,f); if f<best, best=f; PB{k}=y; end, end
 fprintf('== %s %.4f\n',V{k,1},best); for i=id, fprintf('%s=%.4g ',pn{i},PB{k}(i)); end; fprintf('\n'); ax_show(PB{k},C.all); save(fullfile(C.out,'fit_c2.mat'),'PB','V'); end

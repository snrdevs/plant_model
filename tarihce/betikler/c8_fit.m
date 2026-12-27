% C8  Closed-loop fit of valve and oil with friction fixed (c7): 7 training tests (9 s), 3 windows of R0 (rising half), four +-40 mm steps.
addpath(fileparts(pwd)); C=setup(); addpath(pwd); L=load(fullfile(C.out,'friction_v5.mat')); q=L.P{3}; L0=load(fullfile(C.out,'P_v4.mat')); pn=L0.pn;
clear TR; for j=1:7, TR{j}=ax_rec(C.train{j},9); end; TR{8}=ax_rec('20260107',72,66); TR{9}=ax_rec('20260107',101,97); TR{10}=ax_rec('20260107',141,138); z=st_rec('P'); TR(11:14)=z(1:4); for j=11:14, TR{j}.step=5; end   % step scales 30 um, 4 mm/s, 12 N (0.6 bar); at 1/5 of this weight the ringing was over-damped (g2_joint, g3_heldout)

sc=[3.34e-6 .5e-3 .5e-3 1 1445 1 1e-3 6e-3 .3 1e-3 1 6e-5 1e-12 4 20 30 60 67 .01 .01 20 20 1 3e6 3e-3 .06 .3 100 10 5e-4 1e-4 5e-4 7e-3 2e-3];
lb=[2.4e-6 .02e-3 .02e-3 0 300 .3 0 2e-3 0 1e-4 .4 5e-6 0 3 zeros(1,14) 1 0 3e-5 -2e-3 3e-3 4e-4]; lb(27)=-1; ub=[4.4e-6 2e-3 2e-3 200 6000 3 5.5e-3 2e-2 1.5 5e-3 4 1.6e-4 5e-12 5.5 ones(1,14)*1e9 60 1.5e-3 1.5e-3 2e-3 1.4e-2 5e-3];
pini=L0.p4; pini(15:26)=q(1:12); pini(14)=q(13); pini(27)=-1; pini(28)=0; id=[1:5 7:13 30:34]; best=inf; rng(4); tic
for st=1:3, y=pini; V0=[1400 1 1.0e-3;3000 1 1.7e-3;900 1 .5e-3]; y(5:7)=V0(st,:); if st>1, i=setdiff(id,[5 7]); y(i)=min(ub(i),max(lb(i),y(i).*(1+.2*randn(1,numel(i))))); end
 [y,f]=ax_fit(y,id,sc,lb,ub,TR,25); fprintf('start %d cost %.4f %.0fs | ',st,f,toc); fprintf('%s=%.4g ',string([pn(id);num2cell(y(id))])); fprintf('\n'); if f<best, best=f; p5=y; end, end
save(fullfile(C.out,'P_v5.mat'),'p5','pn','id'); assert(p5(27)==-1); ax_show(p5,[C.all(1:12) {'Road'}]);
z=[st_rec('P') st_rec('PI')]; for i=1:13, R=ax_run(z{i},p5); R4=ax_run(z{i},L0.p4); fprintf('%-11s ex %.0f um ev %.1f mm/s epL %.2f bar | v4: %.0f %.1f %.2f | peak v %.0f/%.0f pL %.0f/%.0f\n',z{i}.name,R.ex,R.ev,R.epL,R4.ex,R4.ev,R4.epL,1e3*max(abs(z{i}.v)),1e3*max(abs(R.v)),max(abs(z{i}.F))/20.1,max(abs(R.F))/20.1); end

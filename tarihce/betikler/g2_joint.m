% G2  Joint closed-loop fit: smooth tests + R0 windows + four +-40 mm steps + the 10 mm PI step, step residual weight g.
L=load(fullfile(C.out,'P_v5.mat')); p5=L.p5; pn=L.pn; zz=[st_rec('P') st_rec('PI')]; W={zz{13},zz{1},zz{10}};
clear TR; for j=1:7, TR{j}=ax_rec(C.train{j},9); end; TR{8}=ax_rec('20260107',72,66); TR{9}=ax_rec('20260107',101,97); TR{10}=ax_rec('20260107',141,138); TR(11:15)=zz([1:4 13]);
sc=[3.34e-6 .5e-3 .5e-3 1 1445 1 1e-3 6e-3 .3 1e-3 1 6e-5 1e-12 4 20 30 60 67 .01 .01 20 20 1 3e6 3e-3 .06 .3 100 10 5e-4 1e-4 5e-4 7e-3 2e-3];
lb=[2.4e-6 .02e-3 .02e-3 0 300 .3 0 2e-3 0 1e-4 .4 5e-6 0 4 zeros(1,14) 1 0 3e-5 -2e-3 3e-3 4e-4]; lb(27)=-1; ub=[4.4e-6 2e-3 2e-3 200 9000 3 5.5e-3 2e-2 1.5 5e-3 4 1.6e-4 5e-12 5.2 ones(1,14)*1e9 60 1.5e-3 1.5e-3 2e-3 1.4e-2 5e-3];
id=[1:13 30:34]; Y={}; k=0;
for g=[1 2.5 5], for j=11:15, TR{j}.step=g; end, for st=1:2, y=p5; if st==1, y(5:7)=[2200 .73 1.43e-3]; y(13)=6e-13; else, y(4:7)=[3 5000 1 1.7e-3]; end; [y,f]=ax_fit(y,id,sc,lb,ub,TR,25); k=k+1; Y{k}=y;
 fprintf('g %.1f st %d cost %.2f: ',g,st,f); fprintf('%s=%.3g ',string([pn(id);num2cell(y(id))])); fprintf('\n   '); for j=1:3, R=ax_run(W{j},y); fprintf('| %s  e%.2f v%.1f ',sprintf('%5.0f',rg(R.F/20.106)),R.epL,R.ev); end
 E=zeros(12,3); for j=1:12, R=ax_run(ax_rec(C.all{j},30),y); E(j,:)=[R.ex R.ev R.epL]; end; R=ax_run(ax_rec('Road',60),y); fprintf('\n   smooth med %.1f %.2f %.3f | 2Hz %.0f | BB %.0f %.2f\n',median(E),E(12,1),R.ex,R.ev); end, end
save(fullfile(C.out,'g2.mat'),'Y');
function m=rg(F), F=F-mean(F(end-300:end)); if abs(min(F(20:30)))>max(F(20:30)), F=-F; end; [a,i]=max(F(20:32)); i=i+19; m=a; s=-1; for k=1:4, w=i+3:min(i+8,numel(F)); [q,c]=max(s*F(w)); m=[m s*q]; i=w(1)+c-1; s=-s; end, end %#ok<AGROW>

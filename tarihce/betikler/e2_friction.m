% E2  Leave-one-test-out spread of the friction parameters (elasto-plastic law) and steady-state friction map from the undelayed velocity.
Lf=load(fullfile(C.out,'friction_v4.mat')); p0=Lf.P{4}; Ts=1e-3; [b,a]=butter(2,60/500); [b1,a1]=butter(2,100/500); clear S; nm=C.all;
for j=1:13, D=ax_rec(nm{j}); v=filtfilt(b1,a1,gradient(D.x,Ts)); S(j).v=v; S(j).F=filtfilt(b,a,D.F); S(j).a=filtfilt(b,a,gradient(v,Ts)); S(j).m=D.t>0.3&D.t<D.t(end)-.05; end
s=[20 30 60 67 .01 .01 20 20 1 3e6 3e-3 .06 4 .3]; lb=[2 2 25 25 .001 .001 0 0 .3 2e5 1e-4 1e-3 2.5 0]; ub=[60 60 110 110 .1 .1 90 90 2 2e7 .05 .5 6 .95];
o=optimoptions('lsqnonlin','Display','off','MaxIterations',40,'FiniteDifferenceStepSize',1e-3); X=zeros(7,14);
parfor k=1:7, J=setdiff(1:7,k); z=S(J); fn=@(y) cell2mat(arrayfun(@(q) (filtfilt(b,a,frsim(q.v,y.*s,Ts,'ep'))+y(13)*s(13)*q.a-q.F).*q.m/sqrt(nnz(q.m)),z','UniformOutput',false)); X(k,:)=lsqnonlin(fn,p0./s,lb./s,ub./s,o).*s; end
nn={'Fc+','Fc-','Fs+','Fs-','vs+','vs-','b+','b-','delta','k0','tup','tdn','M','beta'}; for i=1:14, fprintf('%s %.4g  [%.4g %.4g]\n',nn{i},p0(i),min(X(:,i)),max(X(:,i))); end
V=[];Fq=[]; for j=[1:12], q=S(j); w=q.m & abs(q.a)<0.15 & movmax(abs(q.a),101)<0.6 & abs(q.v)>2e-3; V=[V;q.v(w)]; Fq=[Fq;q.F(w)-p0(13)*q.a(w)]; end
ed=[2 3.5 5 7.5 9 11.5 15 18 22 27 33 37 43 47 53 57 63 75 90 105 130 170 210 270 330 420]*1e-3; B=[]; for sg=[1 -1], for i=1:numel(ed)-1, w=sg*V>ed(i)&sg*V<=ed(i+1); if nnz(w)>40, B=[B;sg*median(abs(V(w)))*1e3 median(Fq(w)) iqr(Fq(w)) nnz(w)]; end, end, end
writematrix(B,fullfile(C.out,'v4_fbins.csv')); disp(B); save(fullfile(C.out,'friction_v4_loo.mat'),'X','p0','nn');

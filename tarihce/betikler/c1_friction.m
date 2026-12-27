% C1  Friction identification: Ff = A*pL - M*a from the undelayed velocity; output-error fit on the training tests.
addpath(fileparts(pwd)); [C,V3]=setup(); addpath(pwd); q0=V3.PFR; Ts=1e-3; [b,a]=butter(2,60/500); [b1,a1]=butter(2,100/500);
clear S T P; nm=C.all; for j=1:numel(nm), D=ax_rec(nm{j}); v=filtfilt(b1,a1,gradient(D.x,Ts)); S(j).v=v; S(j).F=filtfilt(b,a,D.F); S(j).a=filtfilt(b,a,gradient(v,Ts)); S(j).m=D.t>0.3 & D.t<D.t(end)-0.05; S(j).mv=S(j).m&abs(v)>2e-3; end
nt=numel(C.train); Fz=@(z) filtfilt(b,a,z);
% parameters scaled: [Fc+ Fc- Fs+ Fs- vs+ vs- b+ b- delta k0 tup tdn M beta]
s=[20 30 60 67 .01 .01 20 20 1 3e6 3e-3 .06 4 .3]; lb=[2 2 25 25 .001 .001 0 0 .3 2e5 1e-4 1e-3 2.5 0]; ub=[60 60 110 110 .1 .1 90 90 2 2e7 .05 .5 6 .95];
mods={'static','lugre','film2','ep'}; fr={[1:9 13],[1:10 13],[1:13],[1:14]}; o=optimoptions('lsqnonlin','Display','off','MaxFunctionEvaluations',4000,'FiniteDifferenceStepSize',1e-3);
res=@(p,md,J) cell2mat(arrayfun(@(z) (Fz(frsim(z.v,p,Ts,md))+p(13)*z.a-z.F).*z.m/sqrt(nnz(z.m)),S(J)','UniformOutput',false));
for k=1:4, best=inf; for st=1:6, p0=min(ub,max(lb,q0.*(1+(st>1)*.35*randn(1,14)))); if k==1, p0(10)=1e-3; end
  fn=@(y) res(setp(p0,fr{k},y.*s(fr{k})),mods{k},1:nt); try,[y,f]=lsqnonlin(fn,p0(fr{k})./s(fr{k}),lb(fr{k})./s(fr{k}),ub(fr{k})./s(fr{k}),o); catch ME, disp(ME.message); continue; end
  if f<best, best=f; P{k}=setp(p0,fr{k},y.*s(fr{k})); end, end
  E=arrayfun(@(j) rms(res(P{k},mods{k},j))*sqrt(numel(S(j).v)),1:numel(nm)); T(k,:)=E;
  fprintf('%-7s train med %.2f  valid med %.2f | %s\n   p=%s\n',mods{k},median(E(1:nt)),median(E(nt+1:end-1)),mat2str(round(E,1)),mat2str(P{k},4)); end
E=arrayfun(@(j) rms(res(q0,'ep',j))*sqrt(numel(S(j).v)),1:numel(nm)); fprintf('v3 param: %s\n',mat2str(round(E,1))); disp(nm)
save(fullfile(C.out,'friction_v4.mat'),'P','T','mods','nm');
function p=setp(p,i,y), p(i)=y; end

% C7  Friction identification with the high-speed data added: 7 slow/medium tests + 3 windows of the rising half of R0 + open-loop run at full command (11 Dec 2025).
%     + the four +-40 mm steps. Held out: 5 sines/triangles, 10 mm PI step, eight 80/160 mm steps (16 Sep 2025).
%     The pressure channels lag the position channel by tp (fitted, common to all records); residual scale: 3 N + 5 %% of the inertia force of the record.
addpath(fileparts(pwd)); [C,V3]=setup(); addpath(pwd); q0=V3.PFR; Ts=1e-3; [b,a]=butter(2,60/500); [b1,a1]=butter(2,100/500); clear S; Fz=@(z) filtfilt(b,a,z);
nm=[C.all(1:12) {'20260107','OL100','STEP'}]; R={}; for j=1:12, R{end+1}=ax_rec(nm{j}); R{end}.w=R{end}.t>.3&R{end}.t<R{end}.t(end)-.05; end
D0=ax_rec('20260107',160); D0.w=(D0.t>66&D0.t<72)|(D0.t>97&D0.t<101)|(D0.t>138&D0.t<141); R{13}=D0;
f=fr_load('C:\_PhD\4_Tez\3_Tests\1_TestData\20251211\txtData\RMC200_all_32 - Trimmed_stepOL_100.txt'); f.F=2.0106e-4*(f.pA-f.pB); f.w=abs(f.x)<.08&f.t>9.9&abs(f.v)>.01; R{14}=f;
D=ax_rec('Step_10mm_NoAcc'); D.w=D.t>.52&D.t<1; R{15}=D; z=st_rec('P'); for i=1:12, D=z{i}; R{end+1}=D; end
for j=1:numel(R), D=R{j}; v=filtfilt(b1,a1,gradient(D.x,Ts)); if j>15, D.w=D.t>.31&D.t<.8; end; q=struct('v',v,'F',Fz(D.F),'a',Fz(gradient(v,Ts)),'m',movmin(D.w,1)); if j==14, q.m=q.m&abs(q.a)<20; end; S(j)=q; end
for j=1:numel(S), S(j).j=gradient(S(j).a,Ts); S(j).sg=hypot(3,.05*4.4*rms(S(j).a(S(j).m))); end; S(14).sg=9;   % open-loop record: its own scatter about the mean
tr=[1:7 13 14 16:19]; s=[20 30 60 67 .01 .01 20 20 1 3e6 3e-3 .06 4 .3 .5e-3]; lb=[2 2 25 25 .001 .001 0 0 .3 2e5 1e-4 1e-3 2.5 0 -2e-3]; ub=[60 60 110 110 .1 .1 90 90 2 2e7 .05 .5 6 .95 2e-3];
mods={'static','lugre','film2','ep'}; fr={[1:9 13 15],[1:10 13 15],[1:13 15],1:15}; o=optimoptions('lsqnonlin','Display','off','MaxIterations',60,'FiniteDifferenceStepSize',1e-3);
Lf=load(fullfile(C.out,'friction_v4.mat')); rng(2); X0=cell(4,5); for k=1:4, for st=1:5, p=[Lf.P{k} .5e-3]; if st>1, p=min(ub,max(lb,p.*(1+.35*randn(1,15)))); end; p(7:8)=max(p(7:8),20); if k==1, p(10)=1e-3; end; X0{k,st}=p; end, end
Y=cell(1,20); G=nan(1,20); parfor n=1:20, [k,st]=ind2sub([4 5],n); p=X0{k,st}; i=fr{k}; Z=S(tr); w=@(y) setp(p,i,y.*s(i)); [y,G(n)]=lsqnonlin(@(y) res(w(y),mods{k},Z,b,a),p(i)./s(i),lb(i)./s(i),ub(i)./s(i),o); Y{n}=w(y); end %#ok<PFBNS>
for k=1:4, [~,st]=min(G(sub2ind([4 5],k*ones(1,5),1:5))); P{k}=Y{sub2ind([4 5],k,st)}; E=arrayfun(@(z) rms(nonzeros(res1(P{k},mods{k},z,b,a))),S); T(k,:)=E; fprintf('%-7s cost %s\n  train %s | R0 %.1f OL %.1f\n  held smooth %s | 10mm %.1f | P steps med %.1f %s\n  p=%s\n',mods{k},mat2str(G(sub2ind([4 5],k*ones(1,5),1:5)),4),mat2str(E(1:7),2),E(13),E(14),mat2str(E(8:12),2),E(15),median(E(20:27)),mat2str(E(16:27),2),mat2str(P{k},4)); end
X=zeros(numel(tr),15); p0=P{3}; parfor q=1:numel(tr), Z=S(tr([1:q-1 q+1:end])); i=fr{3}; y=lsqnonlin(@(y) res(setp(p0,i,y.*s(i)),'film2',Z,b,a),p0(i)./s(i),lb(i)./s(i),ub(i)./s(i),o); X(q,:)=setp(p0,i,y.*s(i)); end %#ok<PFBNS>
nn={'Fc+','Fc-','Fs+','Fs-','vs+','vs-','b+','b-','delta','k0','tup','tdn','M','beta','tp'}; for i=1:15, fprintf('%-5s %.4g [%.4g %.4g]\n',nn{i},p0(i),min(X(:,i)),max(X(:,i))); end
Sf=S; save(fullfile(C.out,'friction_v5.mat'),'P','T','mods','nm','S','tr','X','nn');
function p=setp(p,i,y), p(i)=y; end
function r=res(p,md,Z,b,a), r=cell2mat(arrayfun(@(z) res1(p,md,z,b,a)/sqrt(nnz(z.m))/z.sg,Z','UniformOutput',false)); end
function r=res1(p,md,z,b,a), r=(filtfilt(b,a,frsim(z.v,p(1:14),1e-3,md))+p(13)*(z.a-p(15)*z.j)-z.F).*z.m; end


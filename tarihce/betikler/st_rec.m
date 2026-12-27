function S = st_rec(kind)
% ST_REC  Step tests as cell array of records in the ax_rec format (each starts 20 ms before the step; time starts at 0.301 s because ax_run evaluates t>0.3 s).
%  kind 'P'  : 12 steps of 16 Sep 2025 (+-40, +-80, 160 mm), proportional control 5.4 %/mm, command saturates at 100 %
%  kind 'PI' : 10 mm step under the PI of all other tests
A=2.0106e-4;
if strcmp(kind,'PI'), D=ax_rec('Step_10mm_NoAcc',30); j=find(abs(diff(D.xr))>5e-3); S={cutr(D,D.t(j)-.02,D.t(j)+.9)}; S{1}.name='10 mm (PI)'; return; end
persistent M; if isempty(M), M=readmatrix('C:\_PhD\4_Tez\3_Tests\1_TestData\20250916\txtData\Step_40_80.txt','FileType','text','NumHeaderLines',1,'Delimiter','\t'); end
D.t=M(:,1)-M(1,1); D.xr=M(:,2)/1e3; D.x=M(:,3)/1e3; D.u=M(:,4); D.pA=M(:,6)*1e5; D.pB=M(:,7)*1e5; D.ps=M(:,8)*1e5; D.pr=M(:,9)*1e5; D.v=M(:,12)/1e3; D.qr=0*D.t;
D.F=A*(D.pA-D.pB); D.Kp=5400; D.Ki=0; j=find(abs(diff(D.xr))>5e-3); S=cell(1,numel(j)); D.c=[5400 0 0]; D.ub=0;
for i=1:numel(j), S{i}=cutr(D,D.t(j(i))-.02,D.t(j(i))+.9); S{i}.name=sprintf('%+.0f mm',1e3*(D.xr(j(i)+1)-D.xr(j(i)))); end
end
function D=cutr(D,a,b)
w=D.t>=a&D.t<b; n=numel(D.t); f=fieldnames(D); for i=1:numel(f), if numel(D.(f{i}))==n, D.(f{i})=D.(f{i})(w); end, end; D.t=D.t-D.t(1)+.301;
D.s0=[D.x(1) 0 D.pA(1) D.pB(1) D.u(1)]; D.ub=mean(D.u(end-100:end)); D.c(3)=D.ub; D.step=1;   % null bias = command at rest after the step
end

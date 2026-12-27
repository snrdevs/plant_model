% E1  Validation table, code verification (Simulink vs MATLAB, step halving), ablation, measurement repeatability.
addpath(pwd); L=load(fullfile(C.out,'P_v4.mat')); p4=L.p4; nm=[C.all {'20260107','Road'}]; fid=fopen(fullfile(C.out,'v4_numbers.txt'),'w');
T=table(); clear DD; for j=1:numel(nm), D=ax_rec(nm{j},310); DD{j}=D; if strcmp(nm{j},'20260107'), w0=D.t>=160; D0=D; end
 R=ax_run(D,p4); A=2.0106e-6*10; w=R.m; if strcmp(nm{j},'20260107'), w=w&w0; end   % R0: falling half only
 f=@(y,s) 100*(1-norm(y(w)-s(w))/norm(y(w)-mean(y(w)))); e=D.xr-D.x; es=D.xr-R.x;
 T=[T;{nm{j},1e6*rms(e(w)),1e6*rms(es(w)),1e6*rms(e(w)-es(w)),f(e,es),1e3*rms(D.v(w)),1e3*rms(D.v(w)-R.v(w)),f(D.v,R.v),rms(D.F(w))/20.106,rms(D.F(w)-R.F(w))/20.106,f(D.F,R.F),max(abs(D.u(w)))}]; end %#ok<AGROW>
T.Properties.VariableNames={'test','trk_m','trk_s','dx_um','fit_e','v_rms','dv_mms','fit_v','pL_rms_bar','dpL_bar','fit_pL','umax'}; disp(T); writetable(T,fullfile(C.out,'v4_validation.csv'));
i=[1:12]; h=8:12; fprintf(fid,'median12 dx %.1f dv %.2f dpL %.2f fits %.1f %.1f %.1f | held-out5 dx %.1f dv %.2f dpL %.2f fits %.1f %.1f %.1f\n',median(T{i,[4 7 10 5 8 11]}),median(T{h,[4 7 10 5 8 11]}));
% ablation (all other parameters unchanged)
B={'final',p4}; q=p4; q([30 32])=0; B(end+1,:)={'no large-opening map',q}; q=p4; q(9)=1; B(end+1,:)={'no null correction',q}; q=p4; q(5)=5000; q(6)=1; q(7)=0; B(end+1,:)={'no valve lag',q};
q=p4; q(12)=1.53e-5; B(end+1,:)={'nominal dead volume',q}; Lf=load(fullfile(C.out,'friction_v4.mat')); q=p4; ps=Lf.P{1}; q(15:23)=ps(1:9); q(24)=3e7; q(25:26)=1e-5; q(27)=0; B(end+1,:)={'static friction',q}; q=p4; q(15:22)=0; B(end+1,:)={'no friction',q};
for b=1:size(B,1), E=nan(15,3); for j=1:15, R=ax_run(DD{j},B{b,2}); w=R.m; if j==14, w=w&DD{j}.t>=160; end; E(j,:)=[1e6*rms(R.x(w)-DD{j}.x(w)) 1e3*rms(R.v(w)-DD{j}.v(w)) rms(R.F(w)-DD{j}.F(w))/20.106]; end
 fprintf(fid,'%-22s median12 %.1f %.2f %.2f | step %.0f %.1f %.1f | R0fall %.0f %.1f %.1f | BB %.1f %.2f %.2f | 2Hz %.0f\n',B{b,1},median(E(1:12,:)),E(13,:),E(14,:),E(15,:),E(12,1)); end
% verification
codegen ax_sim20 -args {coder.typeof(0,[Inf 1]),coder.typeof(0,[Inf 1]),coder.typeof(0,[Inf 1]),zeros(1,34),zeros(1,3),zeros(1,5),coder.typeof(0,[Inf 1])} -o ax_sim20_mex -d C:\Users\snr\AppData\Local\Temp\claude\s\123080734272\scratchpad\cg20
for j=1:15, D=ax_rec(nm{j},30); R=ax_run(D,p4); [x2,~,a2,b2]=ax_sim20_mex(D.xr,D.ps,D.pr,p4,D.c,D.s0,0); S=run_v4(D,p4); w=R.m; G(j,:)=[1e6*rms(S.x(w)-R.x(w)) rms(S.F(w)-R.F(w))/20.106 1e6*rms(x2(w)-R.x(w)) rms(2.0106e-4*(a2(w)-b2(w))-R.F(w))/20.106 S.ex R.ex S.eF/20.106 R.eF/20.106]; end
fprintf(fid,'Simulink-MATLAB dx um %s\n dpL bar %s\nstep halving dx %s\n dpL %s\n Simulink ex %s\n MATLAB ex %s\n',mat2str(G(:,1)',3),mat2str(G(:,2)',2),mat2str(G(:,3)',3),mat2str(G(:,4)',2),mat2str(G(:,5)',4),mat2str(G(:,6)',4));
% repeatability of the rig: consecutive periods of the measured record
Pn={'Sine_0.2Hz_80mm_NoAcc',5;'Sine_0.5Hz_30mm_Acc',2;'Sine_1Hz_30mm_Acc',1;'Sine_1.5Hz_30mm_Acc',2/3;'Sine_2Hz_30mm_Acc',.5;'Tri_40mmPs_NoAcc',2;'Tri_60mmPs_Acc_2',NaN;'Tri_50mmPs_NoAcc',NaN};
for j=1:size(Pn,1), D=ax_rec(Pn{j,1}); T0=Pn{j,2}; if isnan(T0), [c,l]=xcorr(detrend(D.xr),'coeff'); c=c(l>500); [~,z]=findpeaks(c); T0=(z(1)+500)/1000; end; n=round(T0*1000); w=(1501:min(numel(D.t)-n,1500+2*n))'; if numel(w)<n/2, continue; end; rr=1e6*rms(D.xr(w+n)-D.xr(w)); e=D.xr-D.x; fprintf(fid,'repeat %s T %.3f: ref %.1f um, e %.1f um, v %.2f mm/s, pL %.2f bar\n',Pn{j,1},T0,rr,1e6*rms(e(w+n)-e(w)),1e3*rms(D.v(w+n)-D.v(w)),rms(D.F(w+n)-D.F(w))/20.106); end
fclose(fid); type(fullfile(C.out,'v4_numbers.txt'));

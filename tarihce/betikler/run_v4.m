function [R,D] = run_v4(D,p)
% RUN_V4  One closed-loop run of plantModel_v4.slx on record D with parameter vector p (P_v4.mat). Nothing is saved.
m='plantModel_v4'; load_system(m); S=consts(); t=D.t; ts=@(y) timeseries(y,t); A=2.0106e-4; si=Simulink.SimulationInput(m);
S.K=p(1); S.k=p(4); f=fieldnames(S); for i=1:numel(f), si=si.setVariable(f{i},S.(f{i})); end
V={'r_m',ts(D.xr),'xc_m',ts(D.x),'u_perc',ts(D.u),'PA_Pa',ts(D.pA),'PB_Pa',ts(D.pB),'P_supply_Pa',ts(D.ps),'P_return_Pa',ts(D.pr),'v_mPs',ts(D.v),'Q_return_m3Ps',ts(D.qr),'F_friction_N',ts(A*(D.pA-D.pB)), ...
 'M_EFF',p(14),'C_T_V3',p(13),'V_DEAD_V3',p(12),'PFR',[p(15:26) p(14) p(27)],'CHF',p(28:29),'PNC',[p(9:11) p(2) p(3) p(8) p(30:34)], ...
 'WV',p(5),'ZV',p(6),'T_DELAY',p(7),'U_BIAS',D.ub,'U0',D.u(1),'X0_IC',D.s0(1),'V0_IC',D.s0(2),'PI_IC',D.u(1)/1000-5*(D.xr(1)-D.x(1))};
for i=1:2:numel(V), si=si.setVariable(V{i},V{i+1}); end
si=si.setBlockParameter([m '/Controller1/Constant'],'Value',num2str(D.Ki/1000),[m '/Plant/Subsystem1/Constant5'],'Value',num2str(p(4)));
si=si.setModelParameter('StopTime',num2str(t(end))); L=sim(si).logsout; g=@(n) interp1(L.getElement(n).Values.Time,squeeze(L.getElement(n).Values.Data),t,'linear','extrap');
R.x=g('xc_m_sim'); R.pA=g('PA_Pa_sim'); R.pB=g('PB_Pa_sim'); R.F=A*(R.pA-R.pB); [b,a]=butter(4,100/500); R.v=filter(b,a,[0;diff(R.x)]/1e-3);
w=t>0.3; R.ex=1e6*rms(R.x(w)-D.x(w)); R.ev=1e3*rms(R.v(w)-D.v(w)); R.eF=rms(R.F(w)-D.F(w));
end

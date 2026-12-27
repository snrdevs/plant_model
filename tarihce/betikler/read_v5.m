function S = read_v5(out,D)
% READ_V5  Simulation result as arrays on the 1 kHz grid of record D. Use after the Run button: S = read_v5(out,D).
%  S.x [m], S.v [m/s] (100 Hz filter of the controller log), S.pA, S.pB [Pa] (0.5 ms late, as logged), S.F = A*pL [N]
%  S.ex [um], S.ev [mm/s], S.eF [N]: RMS difference to the record (meaningful only if D.xr is the reference of the test)
L=out.logsout; t=(0:numel(D.t)-1)'*1e-3; A=2.0106e-4; q=L.getElement('xc_m_sim').Values; if q.Time(end)<t(end)-1e-6, error('The simulation stopped at %.2f s but the record lasts %.2f s. Run prep_v5 again and check the stop time.',q.Time(end),t(end)); end
g=@(n,tt) interp1(L.getElement(n).Values.Time,squeeze(L.getElement(n).Values.Data),tt,'linear','extrap');
S.x=g('xc_m_sim',t); S.pA=g('PA_Pa_sim',max(0,t-5e-4)); S.pB=g('PB_Pa_sim',max(0,t-5e-4)); S.F=A*(S.pA-S.pB); [b,a]=butter(4,100/500); S.v=filter(b,a,[0;diff(S.x)]/1e-3);
w=D.t>0.3; S.ex=1e6*rms(S.x(w)-D.x(w)); S.ev=1e3*rms(S.v(w)-D.v(w)); S.eF=rms(S.F(w)-D.F(w));
end

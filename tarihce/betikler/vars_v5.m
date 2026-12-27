function [V,t] = vars_v5(D,p)
% VARS_V5  All workspace variables that plantModel_v5.slx needs, for record D and parameters p (used by run_v5 and prep_v5).
V=consts(); t=(0:numel(D.t)-1)'*1e-3; ts=@(y) timeseries(y,t); A=2.0106e-4; adv=@(y) interp1(t,y,min(t+5e-4,t(end)));   % supply/return are logged 0.5 ms late
V.K=p(1); V.k=p(4);
V.r_m=ts(D.xr); V.xc_m=ts(D.x); V.u_perc=ts(D.u); V.PA_Pa=ts(D.pA); V.PB_Pa=ts(D.pB); V.P_supply_Pa=ts(adv(D.ps)); V.P_return_Pa=ts(adv(D.pr)); V.v_mPs=ts(D.v); V.Q_return_m3Ps=ts(D.qr); V.F_friction_N=ts(A*(D.pA-D.pB));
V.M_EFF=p(14); V.C_T_V3=p(13); V.V_DEAD_V3=p(12); V.PFR=[p(15:26) p(14) p(27)]; V.CHF=p(28:29); V.PNC=[p(9:11) p(2) p(3) p(8) p(30:34)];
V.WV=p(5); V.ZV=p(6); V.T_DELAY=p(7); V.U_BIAS=D.ub; V.U0=D.u(1); V.X0_IC=D.s0(1); V.V0_IC=D.s0(2); V.PI_IC=D.u(1)/1000-D.Kp/1000*(D.xr(1)-D.x(1));
end

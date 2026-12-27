% D2  as d1, with the spring-state friction law of the final model
% D1  plantModel_v5.slx = copy of plantModel_v3.slx + discrete PI (1 kHz), valve null bias, delay, identified valve map, 0.1 ms plant step.
C=cfg(); m='plantModel_v5'; f=fullfile(pwd,[m '.slx']); bdclose(m); src=fullfile(C.mdl,'plantModel_v3.slx');
copyfile(src,f); fileattrib(f,'+w'); load_system(f); set_param(m,'Solver','ode4','FixedStep','1e-4');
% --- controller: sampled error, backward-Euler integrator, exactly as logged by the RMC200
c=[m '/Controller1']; ph=get_param([c '/Add1'],'PortHandles'); for i=1:2, l=get_param(ph.Inport(i),'Line'); s=get_param(l,'SrcPortHandle'); delete_line(l); z=add_block('simulink/Discrete/Zero-Order Hold',sprintf('%s/ZOH%d',c,i),'SampleTime','1e-3'); zp=get_param(z,'PortHandles'); add_line(c,s,zp.Inport); add_line(c,zp.Outport,ph.Inport(i)); end
pos=get_param([c '/Integrator'],'Position'); delete_block([c '/Integrator']); add_block('simulink/Discrete/Discrete-Time Integrator',[c '/Integrator'],'IntegratorMethod','Integration: Backward Euler','SampleTime','1e-3','InitialCondition','PI_IC','Position',pos);
% --- valve null bias + dead time in front of the spool dynamics
v=[m '/Plant/Subsystem1']; ph=get_param([v '/Valve Dynamics'],'PortHandles'); l=get_param(ph.Inport,'Line'); s=get_param(l,'SrcPortHandle'); delete_line(l);
b=add_block('simulink/Math Operations/Bias',[v '/Null bias'],'Bias','-U_BIAS'); d=add_block('simulink/Continuous/Transport Delay',[v '/Dead time'],'DelayTime','T_DELAY','InitialOutput','U0-U_BIAS');
bp=get_param(b,'PortHandles'); dp=get_param(d,'PortHandles'); add_line(v,s,bp.Inport); add_line(v,bp.Outport,dp.Inport); add_line(v,dp.Outport,ph.Inport);
set_param([v '/Valve Dynamics'],'Numerator','[WV^2]','Denominator','[1 2*ZV*WV WV^2]'); set_param([v '/Constant5'],'Value','56');
% --- function blocks
r=sfroot; ch=r.find('-isa','Stateflow.EMChart'); for i=1:numel(ch), if ~startsWith(ch(i).Path,m), continue; end
 q=ch(i).Script;
 if endsWith(ch(i).Path,'friction_ep_simulink'), q=strrep(q,'Ts = 1e-3;','Ts = 1e-4;'); q=strrep(q,'if z < zb','if beta < 0, z = g + (z - g)*exp(-k0*dx/g);   % spring state (Dahl/LuGre form)'+string(newline)+'elseif z < zb'); q=char(q); ch(i).Script=q; ch(i).SampleTime='1e-4';
 elseif endsWith(ch(i).Path,'Subsystem1/MATLAB Function'), a=strfind(q,'x = x*(1 -'); e=a+find(q(a:end)==newline,1)-1;
  q=[q(1:a-1) 'i1 = x; x = x*(1 - (1-g0_nc)*exp(-(abs(x)/ic_nc)^n_nc));' newline '    x = x - PNC(7)/(1+exp((i1+PNC(6))/PNC(8))) + PNC(9)/(1+exp(-(i1-PNC(10))/PNC(11)));   % measured large-opening offsets' newline q(e+1:end)];
  q=regexprep(q,'\n\s*x0_S = 0\.46e-3[^\n]*',[newline '    x0_S = PNC(4);']); q=regexprep(q,'\n\s*x0_R = 0\.64e-3[^\n]*',[newline '    x0_R = PNC(5);']); ch(i).Script=q; end, end
set_param([m '/Plant/Cylinder_Dynamics/friction_ep_simulink'],'SystemSampleTime','1e-4');
% --- measured initial position and velocity (v3 started from fixed values)
cy=[m '/Plant/Cylinder_Dynamics']; for q={'Integrator','V0_IC';'Integrator2','X0_IC'}', ph=get_param([cy '/' q{1}],'PortHandles'); l=get_param(ph.Inport(end),'Line'); if l>0, delete_line(l); end; set_param([cy '/' q{1}],'InitialConditionSource','internal','InitialCondition',q{2}); end
set_param([cy '/Saturation'],'UpperLimit','inf','LowerLimit','-inf');   % v3 clipped the rod acceleration at 250 m/s^2; the step tests reach about 540
save_system(m,f); disp('saved');

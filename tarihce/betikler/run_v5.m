function [R,D] = run_v5(D,p)
% RUN_V5  One closed-loop run of plantModel_v5.slx on record D with parameter vector p (P_v5.mat). Nothing is saved.
m='plantModel_v5'; 
load_system(m); 

[V,t]=vars_v5(D,p); 
si = Simulink.SimulationInput(m); 

f=fieldnames(V); 
for i=1:numel(f)
    si=si.setVariable(f{i},V.(f{i}));
end
si = si.setBlockParameter([m '/Controller1/Constant'],'Value',num2str(D.Ki/1000),[m '/Controller1/Constant1'],'Value',num2str(D.Kp/1000));
q=[m '/Plant/Subsystem1/Constant5']; 
if getSimulinkBlockHandle(q)>0
    si=si.setBlockParameter(q,'Value',num2str(p(4))); 
end   % newer versions of the model read k from the variable k instead

si=si.setModelParameter('StopTime',num2str(t(end))); R=read_v5(sim(si),D);
end

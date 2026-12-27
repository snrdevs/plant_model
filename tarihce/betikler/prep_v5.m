function D = prep_v5(D,p)
% PREP_V5  Prepare plantModel_v5.slx for the Run button.
%   D = prep_v5;          1 Hz sine test (4 s) with the identified parameters
%   D = prep_v5(D);       your own record or reference (see ax_rec, st_rec)
%   D = prep_v5(D,p);     your own parameter vector as well
% Then press Run and read the result with:  S = read_v5(out,D);  plot(D.t,D.x,D.t,S.x)
% Loads the variables into the base workspace. Sets Kp, Ki and the stop time in the open model; the model file is not saved.
h=fileparts(mfilename('fullpath')); addpath(fileparts(h)); setup(); addpath(h); m='plantModel_v5';
if nargin<1 || isempty(D), D=ax_rec('Sine_1Hz_30mm_Acc',10); end
if nargin<2, L=load(fullfile(h,'..','..','results','P_v5.mat'),'p5'); p=L.p5; end
[V,t]=vars_v5(D,p); f=fieldnames(V); for i=1:numel(f), assignin('base',f{i},V.(f{i})); end
open_system(m); S={[m '/Controller1/Constant'],'Value',D.Ki/1000;[m '/Controller1/Constant1'],'Value',D.Kp/1000;m,'StopTime',t(end);[m '/Plant/Subsystem1/Constant5'],'Value',p(4)};
for i=1:4, if getSimulinkBlockHandle(S{i,1})<=0 && i~=3, continue; end
 if ~isequal(str2double(get_param(S{i,1},S{i,2})),S{i,3}), set_param(S{i,1},S{i,2},num2str(S{i,3},12)); end, end
fprintf('plantModel_v5 is ready: Kp %g %%/m, Ki %g %%/(m s), %.2f s. Press Run, then: S = read_v5(out,D);\n',D.Kp,D.Ki,t(end));
end

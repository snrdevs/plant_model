function [C,V3,BL] = setup()
% paths to the v3 analysis (read only) and a private Simulink cache
here = fileparts(mfilename('fullpath'));
b = fullfile(here,'..','..','20261108','20261121_yeniden');
addpath(here, b, fullfile(b,'src','ortak'), fullfile(b,'src','plant'), fullfile(b,'src','surtunme'), fullfile(b,'modeller'));

cd_ = fullfile(tempdir,'iccc_slcache'); 

if ~exist(cd_,'dir'), mkdir(cd_); end
Simulink.fileGenControl('set','CacheFolder',cd_,'CodeGenFolder',cd_);

C = cfg();

L = load(fullfile(C.par,'P_v3.mat')); 

V3 = L.V3; 

C.out = fullfile(here,'..','results');

load_system(fullfile(C.mdl,'plantModel_v3.slx')); 
load_system(fullfile(C.mdl,'plantModel_base.slx'));

pb = 'plantModel_base/Plant/'; BL = {[pb 'Cylinder_Dynamics/M'],'Value','3.4',[pb 'Pressure_Dynamics/Constant7'],'Value','1.6e9'};
end

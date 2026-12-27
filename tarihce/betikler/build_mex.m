if isfile("ax_sim_mex.mexw64"), clear mex; delete("ax_sim_mex.mexw64"); end   % codegen kept a stale mex once: always build from scratch
delete(gcp('nocreate')); clear mex
addpath(fileparts(pwd)); setup(); addpath(pwd);
codegen ax_sim -args {coder.typeof(0,[Inf 1]),coder.typeof(0,[Inf 1]),coder.typeof(0,[Inf 1]),zeros(1,34),zeros(1,3),zeros(1,5),coder.typeof(0,[Inf 1])} -o ax_sim_mex -d C:\Users\snr\AppData\Local\Temp\claude\s\123080734272\scratchpad\cg

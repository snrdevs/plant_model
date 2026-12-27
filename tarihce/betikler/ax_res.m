function r=ax_res(p,TR)
% Stacked residuals of x (20 um), v (1 mm/s), A*pL (4 N), mean pressure (3 bar); cost 4. w relaxes x and v in proportion to the tracking error when all are at these levels
r=cell(numel(TR),1); for j=1:numel(TR), D=TR{j}; R=ax_run(D,p); m=R.m; n=sqrt(nnz(m)*numel(TR)); w=1+rms(D.xr(m)-D.x(m))/1.5e-3;
 sx=20e-6*w; sv=1e-3*w; sF=4; if isfield(D,'step'), g=D.step; sx=150e-6/g; sv=20e-3/g; sF=60/g; end
 q=[(R.x(m)-D.x(m))/sx; (R.v(m)-D.v(m))/sv; (R.F(m)-D.F(m))/sF; (R.pA(m)+R.pB(m)-D.pA(m)-D.pB(m))/2/3e5]/n; q(~isfinite(q))=1e2; r{j}=max(-1e2,min(1e2,q)); end; r=cell2mat(r);
end

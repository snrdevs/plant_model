function [y,f]=ax_fit(p,id,sc,lb,ub,TR,it)
% Damped Gauss-Newton with a parallel finite-difference Jacobian (bounded)
y=p; id=id(:)'; r=ax_res(y,TR); f=r'*r; mu=1e-2; h=2e-3; n=numel(id);
for i=1:it
  J=zeros(numel(r),n); 
  parfor c=1:n, z=y; st=h*max(1,abs(y(id(c))/sc(id(c))))*sc(id(c)); if z(id(c))+st>ub(id(c)), st=-st; end; z(id(c))=z(id(c))+st; J(:,c)=(ax_res(z,TR)-r)/(st/sc(id(c))); end %#ok<PFBNS>
  H=J'*J; g=J'*r; mus=mu*10.^(-2:.5:3.5); ff=inf(size(mus)); Z=cell(size(mus));
  parfor c=1:numel(mus), act=true(1,n); z=y; for w=1:4, d=zeros(1,n); d(act)=-(H(act,act)+mus(c)*diag(diag(H(act,act))+1e-6))\g(act); z=y; z(id)=z(id)+d.*sc(id); bad=(z(id)<lb(id)|z(id)>ub(id))&act; if ~any(bad), break; end; act=act&~(bad&((y(id)<=lb(id)&d<0)|(y(id)>=ub(id)&d>0))); z=min(ub,max(lb,z)); end; z=min(ub,max(lb,z)); rr=ax_res(z,TR); ff(c)=rr'*rr; Z{c}=z; end %#ok<PFBNS>
  [fn,c]=min(ff); if ~(fn<f), mu=mu*30; if mu>1e4, break; end; continue; end
  dn=(f-fn)/f; y=Z{c}; f=fn; mu=max(1e-6,mus(c)); r=ax_res(y,TR); if dn<2e-4, break; end
end
end

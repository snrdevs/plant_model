function T=ax_show(p,nm)
T=zeros(numel(nm),8); for j=1:numel(nm), D=ax_rec(nm{j}); R=ax_run(D,p); T(j,:)=[R.ex R.ev R.eF R.eFm R.fx R.fv R.fF R.fe]; pm=R.epm; fprintf('  %-24s ex %6.1f ev %5.2f eF %5.1f eFm %5.1f | fit x %.2f v %.1f F %.1f e %.1f pm %.1f\n',nm{j},T(j,:),pm); end
fprintf('  MEDIAN ex %.1f ev %.2f eF %.1f eFm %.1f | %.2f %.1f %.1f %.1f\n',median(T)); end

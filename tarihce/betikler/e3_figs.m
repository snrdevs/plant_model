% E3  Paper figures (vector PDF).
FG=fullfile(fileparts(C.out),'latex','fig'); L=load(fullfile(C.out,'P_v4.mat')); p4=L.p4; Lf=load(fullfile(C.out,'friction_v4.mat')); P=Lf.P{4}; Ps=Lf.P{1};
set(groot,'defaultAxesFontName','Times New Roman','defaultTextFontName','Times New Roman','defaultAxesFontSize',8,'defaultLineLineWidth',0.9,'defaultLegendFontSize',7,'defaultAxesBox','on','defaultAxesXGrid','on','defaultAxesYGrid','on','defaultAxesGridAlpha',0.12);
k_=[0 0 0]; b_=[0 .35 .70]; o_=[.84 .37 0]; W=8.8; lab=@(s) text(.02,.9,s,'Units','normalized','FontSize',8,'BackgroundColor','w','Margin',0.5);
%% friction
[b,a]=butter(2,60/500); [b1,a1]=butter(2,100/500); F=figure('Units','centimeters','Position',[2 2 W 10.2],'Color','w'); tiledlayout(3,1,'TileSpacing','compact','Padding','compact');
nexttile; hold on; B=readmatrix(fullfile(C.out,'v4_fbins.csv')); vv=linspace(0,.21,1500); errorbar(B(:,1),B(:,2),B(:,3)/2,'o','Color',k_,'MarkerSize',2.6,'LineWidth',.5,'CapSize',0);
g=@(d,v) P(d)+(P(d+2)-P(d))*exp(-(v/P(d+4)).^P(9))+P(d+6)*v; plot(1e3*vv,g(1,vv),'Color',b_); plot(-1e3*vv,-g(2,vv),'Color',b_); xlim([-210 210]); ylim([-65 65]); xlabel('velocity (mm/s)'); ylabel('friction (N)'); legend('measured (median, IQR)','model, steady state','Location','southeast','FontSize',6.5); set(findobj(gcf,'Type','legend'),'ItemTokenSize',[10 6]); text(.02,.9,'(a)','Units','normalized','FontSize',8,'BackgroundColor','w','Margin',0.5);
NN={'Sine_1Hz_30mm_Acc',[1.05 2.35];'Sine_1Hz_30mm_Acc',[1.76 1.86]};
for j=1:2, D=ax_rec(NN{j,1}); v=filtfilt(b1,a1,gradient(D.x,1e-3)); Fz=@(z) filtfilt(b,a,z); Fm=Fz(D.F)-P(13)*Fz(gradient(v,1e-3)); Fe=Fz(frsim(v,P,1e-3,'ep')); Fs=Fz(frsim(v,Ps,1e-3,'static')); w=D.t>NN{j,2}(1)&D.t<NN{j,2}(2); t=D.t(w)-NN{j,2}(1);
 nexttile; hold on; plot(t,Fm(w),'Color',k_,'LineWidth',1.1); plot(t,Fs(w),'-.','Color',o_); plot(t,Fe(w),'Color',b_); axis tight; yl=ylim; ylim(yl+[-.08 .55]*diff(yl)); ylabel('friction (N)'); xlabel('time (s)'); text(.95,.12,['(' char(97+j) ')'],'Units','normalized','FontSize',8,'BackgroundColor','w','Margin',0.5); if j==1, legend('measured','static law','elasto-plastic','Location','northeast','Orientation','horizontal'); end, end
exportgraphics(F,fullfile(FG,'friction.pdf'),'ContentType','vector'); exportgraphics(F,fullfile(C.out,'friction.png'),'Resolution',170);
%% valve map, falling half of R0 (not used in the fit)
D=ax_rec('20260107',310); R=ax_run(D,p4); [b,a]=butter(2,60/500); Fz=@(z) filtfilt(b,a,z); F=figure('Units','centimeters','Position',[2 2 W 5.2],'Color','w'); hold on;
Z={D.x,D.pA,D.pB,D.u;R.x,R.pA,R.pB,R.u}; w=find(D.t>240&D.t<270); cl={k_,b_};
for q=1:2, v=Fz(gradient(Z{q,1},1e-3)); pL=Fz(Z{q,2}-Z{q,3}); fl=2.0106e-4*v+(2.0106e-4*.09508+p4(12))/3.2e9*gradient(pL,1e-3); u=Fz(Z{q,4})-D.ub; y=fl./sqrt(max(Fz(D.ps-D.pr)-sign(fl).*pL,1e5)/2)/(p4(1)*2.5e-4); best=inf;
 for d=0:.25:8, ud=interp1(D.t,u,D.t(w)-d*1e-3); X=[ud ones(size(ud))]; r=rms(y(w)-X*(X\y(w))); if r<best, best=r; dl=d; uD=ud; end, end
 ed=-46:1:46; m=nan(1,numel(ed)-1); for i=1:numel(m), z=uD>ed(i)&uD<=ed(i+1); m(i)=median(y(w(z))-uD(z)); end; if q==1, plot(ed(1:end-1)+.5,m,'o','Color',k_,'MarkerSize',2.8); else, plot(ed(1:end-1)+.5,m,'Color',b_); end, fprintf('valve map delay %d: %.2f ms\n',q,dl); end
xlabel('valve command {\itu} - {\itu}_0 (%)'); ylabel('flow deviation (%)'); legend('measured','model','Location','northwest'); xlim([-46 46]);
exportgraphics(F,fullfile(FG,'valve.pdf'),'ContentType','vector'); exportgraphics(F,fullfile(C.out,'valve.png'),'Resolution',170);
%% closed-loop overlay
F=figure('Units','centimeters','Position',[2 2 18 12.4],'Color','w'); tiledlayout(4,3,'TileSpacing','compact','Padding','compact','TileIndexing','columnmajor');
S={'Sine_1Hz_30mm_Acc',[1 3],'sine 1 Hz (held out)';'Tri_60mmPs_Acc_2',[2 6],'triangle 60 mm/s (held out)';'Road',[40 41.5],'broadband record (independent)'}; yl={'{\itx} (mm)','{\itx}_{sim} - {\itx} (\mum)','{\itv} (mm/s)','{\itp}_L (bar)'};
for j=1:3, D=ax_rec(S{j,1},60); R=ax_run(D,p4); w=D.t>S{j,2}(1)&D.t<S{j,2}(2); t=D.t(w)-S{j,2}(1); Y={1e3*D.x,1e3*R.x;[],1e6*(R.x-D.x);1e3*D.v,1e3*R.v;D.F/20.106,R.F/20.106};
 for q=1:4, nexttile; hold on; if q~=2, h1=plot(t,Y{q,1}(w),'Color',k_,'LineWidth',1.5); h2=plot(t,Y{q,2}(w),'Color',[.25 .65 1],'LineWidth',.7); else, plot(t,Y{2,2}(w),'Color',b_); end
  xlim([0 diff(S{j,2})]); axis tight; y0=ylim; ylim(y0+[-.05 .12]*diff(y0)); if j==1, ylabel(yl{q}); end; if q==1, title(S{j,3},'FontWeight','normal','FontSize',8); end; if q==4, xlabel('time (s)'); end; end, end
lg=legend([h1 h2],{'measured','simulated'},'Orientation','horizontal'); lg.Layout.Tile='north';
exportgraphics(F,fullfile(FG,'closedloop.pdf'),'ContentType','vector'); exportgraphics(F,fullfile(C.out,'closedloop.png'),'Resolution',200); close all

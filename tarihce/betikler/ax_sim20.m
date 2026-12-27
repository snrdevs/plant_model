function [x,v,pA,pB,u,F] = ax_sim20(r, ps, pr, p, c, s0, um) %#codegen
% AX_SIM  Closed-loop axis model: discrete PI at 1 kHz (as logged by the RMC200), plant at 0.1 ms.
%  r,ps,pr  logged reference [m], supply/return pressure [Pa] at 1 kHz
%  p  plant parameters (ax_par.m); c = [Kp Ki ub]  (ub: valve null bias in % for this record)
%  s0 = [x v pA pB u]  measured initial state;  um: if numel(um)==numel(r) the logged output drives the plant (open loop)
N = numel(r); Ts = 1e-3; ns = 20; h = Ts/ns; A = 2.0106e-4; BE = 1.6e9;
x = zeros(N,1); v = x; pA = x; pB = x; u = x; F = x;
X = s0(1); V = s0(2); P1 = s0(3); P2 = s0(4);
I = s0(5) - c(1)*(r(1)-X) - c(2)*Ts*(r(1)-X);
K = p(1); xS = p(2); xR = p(3); k = p(4); wv = p(5); zv = p(6); Td = p(7); hy = p(8);
g0 = p(9); ic = p(10); nn = p(11); V0 = A*0.09508 + p(12); CT = p(13); M = p(14); chf = 0;   % p(28): spool rate limit [A/s], 0 = off
chf = chf*1; whf = 2*pi*p(29); ga = p(30);
nd = 160; buf = ones(nd,1)*s0(5); ib = 1; Lf = min(nd-3, Td/h); L = floor(Lf); lf = Lf-L;
i1 = 2.5e-4*(s0(5)-c(3)); i2 = 0; ubk = s0(5);
d0 = 1; if V < 0, d0 = -1; end
PD1 = P1; PD2 = P2;
Fb = d0*p(15)*min(1,abs(V)/1e-3); if d0 < 0, Fb = d0*p(16)*min(1,abs(V)/1e-3); end
vf = V; yh = 0; vh = V; open = numel(um) == N;
for n = 1:N
    e = r(n) - X; I = I + c(2)*Ts*e; un = c(1)*e + I; un = min(100,max(-100,un));
    if open, un = um(n); end
    x(n) = X; v(n) = V; pA(n) = PD1; pB(n) = PD2; u(n) = un;   % pressures as logged: 0.5 ms behind the position
    nq = min(N,n+1); PS = ps(nq); PR = pr(nq);   % supply/return are logged 0.5 ms late too: the value at n+1 is the mean of this interval
     fo = 0;
    for j = 1:ns
        buf(ib) = un; q = ib - L; if q < 1, q = q + nd; end
        q2 = q-1; if q2 < 1, q2 = nd; end
        ud = (1-lf)*buf(q) + lf*buf(q2); ib = ib + 1; if ib > nd, ib = 1; end
        ubk = ud;
        i2 = (i2 + h*wv^2*(2.5e-4*(ubk-c(3)) - i1))/(1 + 2*zv*wv*h + h^2*wv^2); if p(28) > 0, i2 = max(-p(28),min(p(28),i2)); end; i1 = i1 + h*i2;
        ie = i1*(1 - (1-g0)*exp(-(abs(i1)/ic)^nn));
        ie = ie - ga/(1+exp((i1+hy)/p(31))) + p(32)/(1+exp(-(i1-p(33))/p(34)));   % measured large-opening offsets (negative step, positive rise)
        a = abs(ie);
        % two pressure half steps keep the stiff leakage stable
        for m = 1:2
            sS1 = sqrt(max(0,PS-P1)); s1R = sqrt(max(0,P1-PR)); sS2 = sqrt(max(0,PS-P2)); s2R = sqrt(max(0,P2-PR));
            if ie >= 0
                Q1 = K*(sS1*(xS+a) - s1R*xR^2/(xR+k*a)); Q2 = K*(sS2*xS^2/(xS+k*a) - s2R*(xR+a));
            else
                Q1 = K*(sS1*xS^2/(xS+k*a) - s1R*(xR+a)); Q2 = K*(sS2*(xS+a) - s2R*xR^2/(xR+k*a));
            end
            ql = CT*(P1-P2);
            P1 = P1 + h/2*BE/(V0+A*X)*(Q1 - A*V - ql); P2 = P2 + h/2*BE/(V0-A*X)*(Q2 + A*V + ql);
        end
        if j == ns/2, PD1 = P1; PD2 = P2; end
        % friction: elasto-plastic + film state, exact update
        if V >= 0, Fc = p(15); Fs = p(17); vs = p(19); b = p(21); d = 1; else, Fc = p(16); Fs = p(18); vs = p(20); b = p(22); d = -1; end
        g = Fc + (Fs-Fc)*exp(-(max(0,d*vf)/vs)^p(23)); k0 = p(24); be = p(27); dx = abs(V)*h; z = d*Fb; zb = be*g; Lz = (1-be)*g/k0;
        if be < 0, z = g + (z-g)*exp(-k0*dx/g);   % spring state (Dahl/LuGre form), used when beta<0
        elseif z < zb, de = (zb-z)/k0; if dx <= de, z = z + k0*dx; else, z = g + (zb-g)*exp(-(dx-de)/Lz); end
        else, z = g + (z-g)*exp(-dx/Lz); end
        Fb = d*z; if abs(V) > d*vf, tau = p(25); else, tau = p(26); end
        vf = V + (vf-V)*exp(-h/tau); yh = (yh + V - vh)/(1+whf*h); vh = V;
        fr = Fb + b*V + chf*yh; V = V + h/M*(A*(P1-P2) - fr); X = X + h*V; fo = fo + fr/ns;
        if ~(abs(X) < 0.2), X = 0.2; V = 0; end
    end
    F(n) = fo;
end
end

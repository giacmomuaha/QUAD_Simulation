function [T_av, i_av] = bldc_avg(U_td, n_rpm, P, R, L, KE, Imax)
%#codegen
n = max(n_rpm, 100);  om = n*2*pi/60;  E = KE*om/2;
T_av = 0;  i_av = 0;
if U_td > 2*E
    tau = L/R;  Tc = 10/(P*n);  x = Tc/tau;
    Ir = (U_td - 2*E)/R;  Tr = KE*Ir;
    ni = 2*(1 - exp(-x))/(2 - exp(-x));
    Ku = 2*E/U_td;  B = 3*(1 - Ku)/(1 + Ku);
    t1 = (Tc/x)*log(1 + 1.5*((1 - Ku)/(1 + Ku))*ni);  rt = t1/Tc;
    i_av = Ir*(1 - ni/x + rt/B);
    T_av = Tr*(1 - rt/B - (1/x)*(ni/x - 2*rt/B) + rt^2/B);
    if i_av > Imax
        T_av = T_av*Imax/i_av;  i_av = Imax;
    end
end
end
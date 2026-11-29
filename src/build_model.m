kappa = Rotor.pCQ(end)*D/Rotor.pCT(end);         % tỉ số mô-men cản / lực đẩy (m)
G = quad_geometry(Cfg, kappa);
arm1 = G.arm(1,:); arm2 = G.arm(2,:); arm3 = G.arm(3,:); arm4 = G.arm(4,:);
RD1  = G.RD(1,:);  RD2  = G.RD(2,:);  RD3  = G.RD(3,:);  RD4  = G.RD(4,:);
TD1  = Cfg.TD(1);  TD2  = Cfg.TD(2);  TD3  = Cfg.TD(3);  TD4  = Cfg.TD(4);
Quadmodel.Mix = G.Mix;                           % cột: [Phi Theta Psi Altitude]
trim = trim_hover(Quadmodel, Rotor, BLDC, Bat, D, rho, G.beta_eff);
Quadmodel.mc_hover = trim.mc;  BLDC.w0 = trim.w;
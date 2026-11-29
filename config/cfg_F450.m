clear Altitude BLDC Bat Cd Cfg D ESC G Init Phi Psi Quadmodel RD1 RD2 RD3 RD4 Rotor S Sens StopOnEmpty TD1 TD2 TD3 TD4 Theta Wind X Y arm1 arm2 arm3 arm4 gust kappa rho trim turbulence wind_shear;

% --- Hình học: mỗi cột một rotor (1 trước-phải, 2 sau-phải, 3 sau-trái, 4 trước-trái)
Cfg.chi   = [45 135 225 315]*pi/180;   % góc phương vị tay đòn
Cfg.r     = [0.225 0.225 0.225 0.225]; % m, tâm -> trục rotor
Cfg.h     = [-0.03 -0.03 -0.03 -0.03]; % m, NED: âm = rotor cao hơn trọng tâm
Cfg.beta  = [0 0 0 0]*pi/180;          % nghiêng vào tâm (âm = ra ngoài)
Cfg.alpha = [0 0 0 0]*pi/180;          % xoắn quanh tay đòn
Cfg.TD    = [1 -1 1 -1];
Cfg.mix_mode = 'co_dinh';              % 'co_dinh' hoặc 'bu'
% --- Thân, không khí, cánh, động cơ:
Quadmodel.mass    = 1.20;
Quadmodel.Inertia = diag([0.011 0.011 0.021]);
Quadmodel.config  = 0;
Quadmodel.g       = 9.81;
Quadmodel.r       = 0.225;
%% Thân và không khí
rho = 1.225;
S   = [0.020 0.020 0.045];       % m^2
Cd  = [1.1 1.1 1.2];
 

%% Cánh quạt — nạp từ prop_tool (chạy run_prop_fit.m trước)
if isempty(which('rotor_coef.mat'))
    error('Chua co rotor_coef.mat: hay chay run_prop_fit.m truoc');
end
load('rotor_coef.mat', 'Rotor');  % pCT, pCQ, Jmin, Jmax, n_tab, kT_tab, kQ_tab, D
D = Rotor.D;                      % đường kính lấy theo đúng cánh đã fit
 
%% Động cơ + ESC
BLDC.P        = 7;
BLDC.R        = 0.133;
BLDC.L        = 35e-6;
BLDC.KV       = 980;
BLDC.KE       = 1/(BLDC.KV*2*pi/60);
BLDC.i_noload = 0.3;
BLDC.n_ESC    = 0.95;
BLDC.J        = 4.2e-5;
Rotor.ch  = 0;                         % hệ số lực cản rotor (Việc C1)
% --- ESC, pin
ESC.Imax  = 20;                        % A, giới hạn dòng (theo ESC 20 A)
Bat.Ns = 3;  Bat.C_Ah = 5;  Bat.C_rate = 25;
Bat.ocv   = [-0.221 -181.79 0.9696 -1.0694 0.8158 3.5322]; % A B C D E F đường điện áp hở mạch 1 cell
Bat.Rcell = 0.11/Bat.C_rate;           % ohm, nội trở 1 cell
Bat.SOC0  = 1;                         % SOC ban đầu
Bat.Ucut  = 3.3;                       % V/cell, ngưỡng hết pin
% --- Điều kiện đầu, lệnh, gió, cảm biến
Altitude = 1; X = 0; Y = 0; Phi =0; Theta = 0; Psi = 0;
Init.Xe = [0 0 -Altitude];  Init.Vb = [0 0 0];  Init.eul = [0 0 0];
wind_shear = 0; turbulence = 0; gust = 0;
Wind.Ve = [0; 0; 0];                   % m/s, gió không đổi trong hệ Trái Đất (NED)
Sens.v_delay = 0;  Sens.v_rate = 0;  Sens.v_noise = 0;   % Việc C3

StopOnEmpty = 0;  % dừng khi pin hết
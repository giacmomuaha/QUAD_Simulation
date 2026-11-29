function trim = trim_hover(Q, Rotor, M, Bat, D, rho, beta, Imax)
% TRIM_HOVER  Tìm điểm cân bằng lơ lửng: tổng lực nâng = trọng lượng.
%
%   trim = trim_hover(Quadmodel, Rotor, BLDC, Bat, D, rho, beta)
%   trim = trim_hover(..., Imax)     % có giới hạn dòng ESC (mặc định: không giới hạn)
%
% Đi ngược chuỗi truyền động:
%   lực đẩy cần có -> vòng quay -> mô-men cản -> điện áp động cơ -> mức ga.
%
% Mọi tham số pin lấy từ struct Bat (Bat.ocv, Bat.Rcell, Bat.SOC0), đúng như
% khối Battery và Power_bus trong Simulink. Mô hình động cơ gọi bldc_avg.m,
% cùng một hàm với 4 khối BLDC. Không còn hằng số gõ cứng trong file này.
%
% Giả thiết: 4 rotor giống nhau, lơ lửng cùng vòng quay (cấu hình đối xứng).
%
% Kết quả:
%   trim.mc    mức ga lơ lửng (%)            -> Quadmodel.mc_hover
%   trim.w     tốc độ góc rotor (rad/s)      -> BLDC.w0
%   trim.rpm   vòng quay (vòng/phút)
%   trim.T     lực đẩy mỗi rotor (N)         trim.Q     mô-men cản mỗi rotor (N.m)
%   trim.i     dòng mỗi động cơ (A)          trim.U_td  điện áp đặt lên động cơ (V)
%   trim.Ibat  dòng pin (A)                  trim.Ubat  điện áp thanh cái (V)
%   trim.Pbat  công suất pin (W)             trim.Pshaft công suất trục 4 rotor (W)
%   trim.SOC   SOC dùng để tính

if nargin < 8 || isempty(Imax), Imax = inf; end
N = 4;                                           % số rotor

%% 1) Lực đẩy mỗi rotor -> vòng quay (J = 0 khi lơ lửng)
T   = Q.mass*Q.g/(N*cos(beta));
CT0 = Rotor.pCT(end);  CQ0 = Rotor.pCQ(end);
nt  = Rotor.n_tab/60;                            % vòng/giây
clip = @(x) min(max(x, nt(1)), nt(end));         % Clip như Lookup Table trong Simulink
n   = sqrt(T/(rho*D^4*CT0));                     % đoán ban đầu
for it = 1:30                                    % lặp vì kT phụ thuộc chính n
    kT = interp1(nt, Rotor.kT_tab, clip(n));
    n  = sqrt(T/(rho*D^4*CT0*kT));
end
if n < nt(1) || n > nt(end)
    warning('trim_hover:range', ...
        'Vong quay lo lung %.0f rpm nam ngoai bang kT/kQ (%.0f-%.0f rpm): he so dang giu o bien.', ...
        60*n, 60*nt(1), 60*nt(end));
end
kQ = interp1(nt, Rotor.kQ_tab, clip(n));
Qa = rho*n^2*D^5*CQ0*kQ;                         % mô-men cản khí động

%% 2) Pin: điện áp hở mạch và nội trở, lấy từ Bat
SOC = 1;
if isfield(Bat, 'SOC0'), SOC = Bat.SOC0; end
s    = max(0, min(1, SOC));
c    = Bat.ocv;                                  % [A B C D E F]
Voc  = Bat.Ns*(c(1)*exp(c(2)*s) + c(3)*s^3 + c(4)*s^2 + c(5)*s + c(6));
Rint = Bat.Ns*Bat.Rcell;
e    = M.n_ESC;

%% 3) Điện áp động cơ sao cho T_av - KE*i0 = Qa (chia đôi)
% Mô-men tăng đơn điệu theo U nên nghiệm duy nhất.
Tnet = @(U) net_torque(U, 60*n, M, Imax);
lo = M.KE*2*pi*n;                                % = 2E: dưới mức này động cơ không dẫn
hi = e*Voc;                                      % ga 100 %, chưa tính sụt áp
if Tnet(hi) < Qa
    error('trim_hover:power', ...
        'Khong lo lung duoc: o ga 100 %% dong co van thieu mo-men (can %.4f N.m). Kiem tra khoi luong, canh, KV, Imax.', Qa);
end
for k = 1:60
    U = 0.5*(lo + hi);
    if Tnet(U) < Qa, lo = U; else, hi = U; end
end
U = 0.5*(lo + hi);
[~, i] = bldc_avg(U, 60*n, M.P, M.R, M.L, M.KE, Imax);

%% 4) Mức ga d từ cân bằng thanh cái
%   U_td = e*d*U_bat,  U_bat = Voc - Rint*I_bat,  I_bat = N*d*i
%   => N*Rint*i*e*d^2 - e*Voc*d + U = 0   (lấy nghiệm nhỏ)
a = N*Rint*i*e;
if a < 1e-12
    d = U/(e*Voc);                               % pin lý tưởng hoặc dòng bằng 0
else
    disc = (e*Voc)^2 - 4*a*U;
    if disc < 0
        error('trim_hover:battery', ...
            'Khong lo lung duoc: pin sut ap qua lon (Rint = %.4f ohm, i = %.1f A moi dong co).', Rint, i);
    end
    d = (e*Voc - sqrt(disc))/(2*a);
end
if d > 1
    error('trim_hover:throttle', 'Khong lo lung duoc: can ga %.0f %% (> 100 %%).', 100*d);
end

%% 5) Kết quả
trim.mc     = 100*d;
trim.w      = 2*pi*n;
trim.rpm    = 60*n;
trim.T      = T;
trim.Q      = Qa;
trim.i      = i;
trim.U_td   = U;
trim.Ibat   = N*d*i;
trim.Ubat   = Voc - Rint*trim.Ibat;
trim.Pbat   = trim.Ubat*trim.Ibat;
trim.Pshaft = N*Qa*trim.w;
trim.SOC    = s;
end

% -------------------------------------------------------------------------
function Tn = net_torque(U, n_rpm, M, Imax)
% Mô-men còn lại trên trục sau tổn hao không tải: T_av - KE*i0
[T_av, ~] = bldc_avg(U, n_rpm, M.P, M.R, M.L, M.KE, Imax);
Tn = T_av - M.KE*M.i_noload;
end

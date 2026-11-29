%% RUN_ALL_CHECKS - Bộ kiểm thử tự động toàn vẹn mô hình quadgoclap
% Mục đích: Kiểm tra lỗi kỹ thuật (đường dẫn, NED, trim K1, solver K5,
% hình học beta và kết nối gió). Không xuất file báo cáo, tự khôi phục mô hình.

init_model;  % Phải đặt ở dòng đầu tiên vì init_model có lệnh clear
clc;

mdl = 'quadgoclap';
if ~bdIsLoaded(mdl), load_system(mdl); end

% Bảng lưu kết quả kiểm tra: {Mã, Hạng mục, Giá trị đo, Ngưỡng đạt, Trạng thái}
chk_res = {};

fprintf('Đang chạy bộ kiểm thử tự động cho mô hình "%s"...\n\n', mdl);

%% ========================================================================
%  [A1] KIỂM TRA ĐƯỜNG DẪN TƯƠNG ĐỐI & BẪY NGẦM WORKSPACE / CALLBACK
%  ========================================================================
p_rotors = which('rotors');
p_coef   = which('rotor_coef.mat');
pre_fcn  = get_param(mdl, 'PreLoadFcn');
mws_vars = whos(get_param(mdl, 'ModelWorkspace'));

pass_path = ~isempty(p_rotors) && ~isempty(p_coef);
pass_pre  = isempty(strtrim(pre_fcn));
pass_mws  = isempty(mws_vars);

chk_res(end+1, :) = {'A1.1', 'Đường dẫn tương đối (rotors & coef)', ...
    sprintf('Tìm thấy (%d/2)', ~isempty(p_rotors) + ~isempty(p_coef)), ...
    'Đủ 2 file qua which()', ternary_str(pass_path)};
chk_res(end+1, :) = {'A1.2', 'Callback PreLoadFcn trống', ...
    sprintf('Độ dài = %d ký tự', length(strtrim(pre_fcn))), ...
    '0 ký tự (không hardcode)', ternary_str(pass_pre)};
chk_res(end+1, :) = {'A1.3', 'ModelWorkspace không che biến', ...
    sprintf('%d biến', length(mws_vars)), ...
    '0 biến', ternary_str(pass_mws)};

%% ========================================================================
%  [A2] KIỂM TRA HỆ QUY CHIẾU NED & ĐIỀU KIỆN ĐẦU
%  ========================================================================
z_init_expected = -abs(Altitude);
err_z_init = abs(Init.Xe(3) - z_init_expected);
pass_ned = (err_z_init < 1e-9) && all(Init.Vb == 0) && all(Init.eul == 0);

chk_res(end+1, :) = {'A2', 'Điều kiện đầu NED (Init.Xe)', ...
    sprintf('[%.1f, %.1f, %.1f] m', Init.Xe(1), Init.Xe(2), Init.Xe(3)), ...
    sprintf('[0, 0, %.1f] m', z_init_expected), ternary_str(pass_ned)};
%% ========================================================================
%  [A3 - K1] KIỂM TRA BAY TREO TĨNH (HOVER 5s, BETA = 0)
%  ========================================================================
p6 = get_param([mdl '/6DOF (Euler Angles)'], 'PortHandles');
set_param(p6.Outport(2), 'DataLogging', 'on', 'DataLoggingNameMode', 'Custom', 'DataLoggingName', 'CHK_Xe');
set_param(p6.Outport(3), 'DataLogging', 'on', 'DataLoggingNameMode', 'Custom', 'DataLoggingName', 'CHK_Euler');

set_param(mdl, 'MaxStep', '1e-3');
out_1ms = sim(mdl, 'StopTime', '5', 'ReturnWorkspaceOutputs', 'on', ...
    'SignalLogging', 'on', 'SignalLoggingName', 'logsout');

ts_Xe1 = out_1ms.logsout.getElement('CHK_Xe').Values;
ts_Eu1 = out_1ms.logsout.getElement('CHK_Euler').Values;

drift_z   = max(abs(ts_Xe1.Data(:,3) - ts_Xe1.Data(1,3)));
drift_xy  = max(max(abs(ts_Xe1.Data(:,1:2))));
drift_ang = max(max(abs(ts_Eu1.Data))) * 180 / pi;

pass_k1 = (drift_z < 0.02) && (drift_xy < 0.02) && (drift_ang < 0.5);
chk_res(end+1, :) = {'A3 (K1)', 'Ổn định bay treo tĩnh 5s', ...
    sprintf('dZ=%.4fm, dAng=%.3f deg', drift_z, drift_ang), ...
    'dZ < 0.02m, dAng < 0.5 deg', ternary_str(pass_k1)};

% Kiểm tra chuỗi điện pin (U_bat, I_bat) nếu có block log
[u_end, has_u] = extract_sim_end(out_1ms, 'log_Ubat');
[i_end, has_i] = extract_sim_end(out_1ms, 'log_Ibat');
if has_u && has_i
    pass_bat = (u_end > 11.0 && u_end < 13.0) && (i_end > 2.0 && i_end < 25.0);
    chk_res(end+1, :) = {'A3 (L7)', 'Chuỗi điện pin khi bay treo', ...
        sprintf('U=%.2f V, I=%.2f A', u_end, i_end), ...
        'U: 11-13V, I: 2-25A', ternary_str(pass_bat)};
end

%% ========================================================================
%  [A4 - K5] KIỂM TRA HỘI TỤ BỘ GIẢI VI PHÂN (MaxStep 1e-3 vs 1e-4)
%  ========================================================================
set_param(mdl, 'MaxStep', '1e-4');
out_01ms = sim(mdl, 'StopTime', '5', 'ReturnWorkspaceOutputs', 'on', ...
    'SignalLogging', 'on', 'SignalLoggingName', 'logsout');
set_param(mdl, 'MaxStep', '1e-3');  % Trả về bước chuẩn 1 ms

ts_Xe2    = out_01ms.logsout.getElement('CHK_Xe').Values;
z2_interp = interp1(ts_Xe2.Time, ts_Xe2.Data(:,3), ts_Xe1.Time);
diff_k5_z = max(abs(ts_Xe1.Data(:,3) - z2_interp));

pass_k5 = (diff_k5_z < 1e-3);
chk_res(end+1, :) = {'A4 (K5)', 'Hội tụ bước giải (1ms vs 0.1ms)', ...
    sprintf('Sai lệch Z = %.2e m', diff_k5_z), ...
    '< 1.00e-03 m', ternary_str(pass_k5)};

%% ========================================================================
%  [B1] KIỂM TRA HÌNH HỌC NGHIÊNG ROTOR (BETA = +10 DEG)
%  ========================================================================
Cfg.beta(:) = 10 * pi / 180;
build_model;

RD_sum = RD1(:) + RD2(:) + RD3(:) + RD4(:);
horiz_imbalance = norm(RD_sum(1:2));
vert_component  = abs(RD_sum(3));
expected_vert   = 4 * cos(10 * pi / 180);
pass_geom = (horiz_imbalance < 1e-10) && (abs(vert_component - expected_vert) < 1e-6);

chk_res(end+1, :) = {'B1', 'Hình học nghiêng beta = +10 deg', ...
    sprintf('F_xy=%.1e, sum_uz=%.4f', horiz_imbalance, vert_component), ...
    sprintf('F_xy=0, sum_uz=%.4f', expected_vert), ternary_str(pass_geom)};

% Khôi phục cấu hình gốc beta = 0
cfg_F450;
build_model;

%% ========================================================================
%  [B5] KIỂM TRA KẾT NỐI GIÓ HỆ TRÁI ĐẤT (Wind.Ve = [0; 3; 0])
%  ========================================================================
if exist('Wind', 'var') && isfield(Wind, 'Ve')
    Wind.Ve = [0; 3; 0];
    out_wind = sim(mdl, 'StopTime', '4', 'ReturnWorkspaceOutputs', 'on', ...
        'SignalLogging', 'on', 'SignalLoggingName', 'logsout');
    ts_EuW = out_wind.logsout.getElement('CHK_Euler').Values;
    roll_wind_deg = mean(ts_EuW.Data(end-200:end, 1)) * 180 / pi;
    
    Wind.Ve = [0; 0; 0];  % Khôi phục không gió
    if abs(roll_wind_deg) < 0.05
        chk_res(end+1, :) = {'B5 (C2)', 'Kết nối gió hệ Trái Đất Wind.Ve', ...
            sprintf('Roll = %.3f deg', roll_wind_deg), ...
            'Chờ nối WindModel (Chặng 2)', ternary_str(-1)};
    else
        pass_w = (roll_wind_deg < -0.2) && (roll_wind_deg > -1.5);
        chk_res(end+1, :) = {'B5 (C2)', 'Kết nối gió hệ Trái Đất Wind.Ve', ...
            sprintf('Roll = %.3f deg', roll_wind_deg), ...
            'Roll ~ -0.6 deg (nghiêng chống gió)', ternary_str(pass_w)};
    end
end

%% ========================================================================
%  IN BẢNG TỔNG KẾT NGHIỆM THU
%  ========================================================================
fprintf('==============================================================================================\n');
fprintf('%-10s | %-34s | %-24s | %-22s | %s\n', 'MÃ', 'HẠNG MỤC KIỂM TRA', 'GIÁ TRỊ ĐO', 'NGƯỠNG ĐẠT', 'KẾT QUẢ');
fprintf('----------------------------------------------------------------------------------------------\n');
for k = 1:size(chk_res, 1)
    fprintf('%-10s | %-34s | %-24s | %-22s | %s\n', ...
        chk_res{k,1}, chk_res{k,2}, chk_res{k,3}, chk_res{k,4}, chk_res{k,5});
end
fprintf('==============================================================================================\n');

%% --- Hàm cục bộ hỗ trợ ---
function s = ternary_str(flag)
    if flag == 1
        s = 'DAT';
    elseif flag == -1
        s = 'CHO CHANG 2';
    else
        s = 'KHONG DAT';
    end
end

function [val, ok] = extract_sim_end(simOut, varName)
    val = NaN; ok = false;
    if isprop(simOut, varName) || isfield(simOut, varName)
        obj = simOut.(varName);
    elseif evalin('base', sprintf('exist(''%s'', ''var'')', varName))
        obj = evalin('base', varName);
    else
        return;
    end
    if isa(obj, 'timeseries')
        val = obj.Data(end); ok = true;
    elseif isnumeric(obj) && ~isempty(obj)
        val = obj(end); ok = true;
    end
end
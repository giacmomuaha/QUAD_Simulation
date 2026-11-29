%% chaymophong.m
% Hậu xử lý và xuất toàn bộ log mô phỏng (trạng thái bay + hệ thống điện) từ logsout ra CSV

% 1) Lấy đối tượng logsout từ Base Workspace (hỗ trợ cả 2 chế độ ReturnWorkspaceOutputs)
if exist('logsout', 'var')
    logs = logsout;
elseif exist('out', 'var') && isprop(out, 'logsout')
    logs = out.logsout;
else
    error('Chua tim thay bien logsout. Hay bam Run mo phong tren Simulink truoc!');
end

% 2) Trích xuất toàn bộ tín hiệu đã gắn cờ Signal Logging
sig_Xe   = logs.get('Xe').Values;       % Vị trí [X, Y, Z] (m)
sig_eul  = logs.get('Euler').Values;      % Góc Euler [phi, theta, psi] (rad)
sig_n    = logs.get('n(i)').Values;  % Tốc độ 4 rotor [n1..n4] (vòng/giây)
sig_Ubat = logs.get('U_bat').Values;     % Điện áp pin (V)
sig_Ibat = logs.get('I_bat').Values;     % Dòng điện pin (A)

% 3) Nội suy tất cả kênh về lưới thời gian đều (100 Hz)
t_end  = sig_Xe.Time(end);
t_grid = (0:0.01:t_end)';

Xe_i   = interp1(sig_Xe.Time,   squeeze(sig_Xe.Data),   t_grid, 'linear', 'extrap');
eul_i  = interp1(sig_eul.Time,  squeeze(sig_eul.Data),  t_grid, 'linear', 'extrap') * 180/pi;
n_i    = interp1(sig_n.Time,    squeeze(sig_n.Data),    t_grid, 'linear', 'extrap');
Ubat_i = interp1(sig_Ubat.Time, squeeze(sig_Ubat.Data), t_grid, 'linear', 'extrap');
Ibat_i = interp1(sig_Ibat.Time, squeeze(sig_Ibat.Data), t_grid, 'linear', 'extrap');

% Đảm bảo kích thước ma trận dạng [N_mẫu x Số_kênh]
if size(Xe_i, 1)  ~= length(t_grid), Xe_i  = Xe_i.';  end
if size(eul_i, 1) ~= length(t_grid), eul_i = eul_i.'; end
if size(n_i, 1)   ~= length(t_grid), n_i   = n_i.';   end

% 4) Tạo thư mục results/ và lưu bảng kết quả ra file CSV
root    = fileparts(mfilename('fullpath'));
res_dir = fullfile(root, 'results');
if ~isfolder(res_dir)
    mkdir(res_dir);
end

T_log = table(t_grid, ...
    Xe_i(:,1), Xe_i(:,2), Xe_i(:,3), ...
    eul_i(:,1), eul_i(:,2), eul_i(:,3), ...
    n_i(:,1), n_i(:,2), n_i(:,3), n_i(:,4), ...
    Ubat_i(:), Ibat_i(:), ...
    'VariableNames', {'Time_s', 'X_m', 'Y_m', 'Z_m', ...
                      'Roll_deg', 'Pitch_deg', 'Yaw_deg', ...
                      'n1_rps', 'n2_rps', 'n3_rps', 'n4_rps', ...
                      'Ubat_V', 'Ibat_A'});

if exist('Cfg', 'var')
    beta_deg = round(Cfg.beta(1)*180/pi);
else
    beta_deg = 0;
end

csv_name = sprintf('log_mophong_beta_%+03ddeg.csv', beta_deg);
csv_path = fullfile(res_dir, csv_name);
writetable(T_log, csv_path);

% 5) In tóm tắt đối chiếu tiêu chí nghiệm thu K1
fprintf('--- KET QUA MO PHONG (beta = %+d deg, t = %.1f s) ---\n', beta_deg, t_end);
fprintf('Vi tri cuoi [X, Y, Z]: [%.3f, %.3f, %.3f] m\n', Xe_i(end,1), Xe_i(end,2), Xe_i(end,3));
fprintf('Toc do rotor trung binh: %.2f rps \nUbat: %.2f V \nIbat: %.2f A\n', ...
    mean(n_i(end,:)), Ubat_i(end), Ibat_i(end));
fprintf('Da xuat toan bo log tu logsout ra: %s\n', csv_path);
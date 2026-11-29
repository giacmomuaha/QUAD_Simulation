function Plot_yout()

% Vẽ đồ thị trạng thái bay & động cơ từ kết quả Simulink, hỏi xác nhận trước khi lưu vào results/

% 1) Lấy dữ liệu yout, tout từ Base Workspace
has_base = evalin('base', 'exist(''yout'', ''var'') && exist(''tout'', ''var'')');
has_out  = evalin('base', 'exist(''out'', ''var'')');

if has_base
    A = evalin('base', 'yout');
    T = evalin('base', 'tout');
elseif has_out
    out_obj = evalin('base', 'out');
    A = out_obj.yout;
    T = out_obj.tout;
else
    errordlg('Chưa có dữ liệu mô phỏng (yout, tout). Hãy bấm Run trên Simulink trước!', 'Thiếu dữ liệu');
    return;
end

close all;
[~, column] = size(A);
PC = (column >= 26);

% Giải nén các kênh tín hiệu theo chuẩn quadPlots
P = A(:,1);  Q = A(:,2);  R = A(:,3);
Phi   = A(:,4)*180/pi;
Theta = A(:,5)*180/pi;
Psi   = A(:,6)*180/pi;
U = A(:,7);  V = A(:,8);  W = A(:,9);
X = A(:,10); Y = A(:,11); Z = A(:,12);
Z_cmd     = A(:,13);
Phi_cmd   = A(:,14)*180/pi;
Theta_cmd = A(:,15)*180/pi;
Psi_cmd   = A(:,16)*180/pi;
mc1 = A(:,17); mc2 = A(:,18); mc3 = A(:,19); mc4 = A(:,20);
w1  = A(:,21); w2  = A(:,22); w3  = A(:,23); w4  = A(:,24);

if PC
    X_cmd = A(:,25);
    Y_cmd = A(:,26);
end

% Xử lý kênh công suất Pw (từ cột 27 của yout hoặc tính từ Ubat*Ibat trong logsout)
has_Pw = false;
if column >= 27
    Pw = A(:,27);
    has_Pw = true;
elseif evalin('base', 'exist(''logsout'', ''var'')')
    logs = evalin('base', 'logsout');
    try
        u_sig = logs.get('Ubat').Values;
        i_sig = logs.get('Ibat').Values;
        U_i = interp1(u_sig.Time, squeeze(u_sig.Data), T, 'linear', 'extrap');
        I_i = interp1(i_sig.Time, squeeze(i_sig.Data), T, 'linear', 'extrap');
        Pw = U_i(:) .* I_i(:);
        has_Pw = true;
    catch
        has_Pw = false;
    end
end

% 2) Vẽ Figure 1: Các biến trạng thái bay (6DOF)
fig1 = figure('Name', 'Trang thai bay 6DOF', 'NumberTitle', 'off', 'Position', [80, 60, 1200, 780]);

subplot(5,3,1); plot(T,P,'b'); xlabel('Time (s)'); ylabel('rad/s'); xlim([min(T) max(T)]); title('P'); grid on;
subplot(5,3,2); plot(T,Q,'r'); xlabel('Time (s)'); ylabel('rad/s'); xlim([min(T) max(T)]); title('Q'); grid on;
subplot(5,3,3); plot(T,R,'g'); xlabel('Time (s)'); ylabel('rad/s'); xlim([min(T) max(T)]); title('R'); grid on;

subplot(5,3,4); plot(T,Phi,'b', T,Phi_cmd,'k--'); xlabel('Time (s)'); ylabel('deg'); xlim([min(T) max(T)]); title('Phi'); grid on;
subplot(5,3,5); plot(T,Theta,'r', T,Theta_cmd,'k--'); xlabel('Time (s)'); ylabel('deg'); xlim([min(T) max(T)]); title('Theta'); grid on;
subplot(5,3,6); plot(T,Psi,'g', T,Psi_cmd,'k--'); xlabel('Time (s)'); ylabel('deg'); xlim([min(T) max(T)]); title('Psi'); grid on;

subplot(5,3,7); plot(T,U,'b'); xlabel('Time (s)'); ylabel('m/s'); xlim([min(T) max(T)]); title('U'); grid on;
subplot(5,3,8); plot(T,V,'r'); xlabel('Time (s)'); ylabel('m/s'); xlim([min(T) max(T)]); title('V'); grid on;
subplot(5,3,9); plot(T,W,'g'); xlabel('Time (s)'); ylabel('m/s'); xlim([min(T) max(T)]); title('W'); grid on;

subplot(5,3,10); plot(T,X,'b');
if PC, hold on; plot(T,X_cmd,'k--'); hold off; end
xlabel('Time (s)'); ylabel('m'); xlim([min(T) max(T)]); title('X'); grid on;

subplot(5,3,11); plot(T,Y,'r');
if PC, hold on; plot(T,Y_cmd,'k--'); hold off; end
xlabel('Time (s)'); ylabel('m'); xlim([min(T) max(T)]); title('Y'); grid on;

subplot(5,3,12); plot(T,Z,'g', T,Z_cmd,'k--');
xlabel('Time (s)'); ylabel('m'); xlim([min(T) max(T)]); title('Z'); grid on;

if has_Pw
    subplot(5,3,14); plot(T,Pw,'r');
    xlabel('Time (s)'); ylabel('Power (W)'); xlim([min(T) max(T)]); title('Pw'); grid on;
end

% 3) Vẽ Figure 2: Lệnh ga và tốc độ 4 động cơ
fig2 = figure('Name', 'Dap ung 4 Dong co', 'NumberTitle', 'off', 'Position', [140, 90, 950, 720]);

mc_all = {mc1, mc2, mc3, mc4};
w_all  = {w1, w2, w3, w4};
for idx = 1:4
    subplot(4,1,idx);
    yyaxis left;  plot(T, mc_all{idx}); ylabel('Throttle (%)');
    yyaxis right; plot(T, w_all{idx});  ylabel('Speed');
    xlabel('Time (s)'); xlim([min(T) max(T)]);
    title(sprintf('Motor %d', idx)); grid on;
end

drawnow; % Hiển thị xong cả 2 hình trước khi bật hộp thoại hỏi

% 4) Hộp thoại hỏi xác nhận trước khi lưu vào results/
choice = questdlg('Bạn có muốn lưu 2 đồ thị này vào thư mục results/ không?', ...
                  'Xác nhận lưu đồ thị', ...
                  'Lưu (.png & .fig)', 'Chỉ lưu .png', 'Không lưu', ...
                  'Lưu (.png & .fig)');

if isempty(choice) || strcmp(choice, 'Không lưu')
    fprintf('Da ve do thi (khong luu file).\n');
    return;
end

% 5) Tạo đường dẫn tương đối tới thư mục results/ và lưu file
root_dir = fileparts(fileparts(mfilename('fullpath'))); % Lùi 1 cấp từ analysis/ về gốc dự án
res_dir  = fullfile(root_dir, 'results');
if ~isfolder(res_dir)
    mkdir(res_dir);
end

% Lấy góc beta và mốc thời gian để đặt tên file không bị ghi đè nhầm
if evalin('base', 'exist(''Cfg'', ''var'')')
    beta_deg = round(evalin('base', 'Cfg.beta(1)*180/pi'));
else
    beta_deg = 0;
end
time_tag = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
base_name1 = sprintf('dothi_trangthai_beta_%+03ddeg_%s', beta_deg, time_tag);
base_name2 = sprintf('dothi_dongco_beta_%+03ddeg_%s', beta_deg, time_tag);

exportgraphics(fig1, fullfile(res_dir, [base_name1 '.png']), 'Resolution', 300);
exportgraphics(fig2, fullfile(res_dir, [base_name2 '.png']), 'Resolution', 300);

if strcmp(choice, 'Lưu (.png & .fig)')
    savefig(fig1, fullfile(res_dir, [base_name1 '.fig']));
    savefig(fig2, fullfile(res_dir, [base_name2 '.fig']));
end

fprintf('Da luu thanh cong 2 do thi vao: %s\n', res_dir);
end
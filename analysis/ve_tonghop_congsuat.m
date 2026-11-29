function ve_tonghop_congsuat()

% Doc bang tong hop 'results/tonghop_congsuat_beta.csv', in bang hieu suat
% va xuat 2 do thi 300 DPI vao thu muc results/:
%   1) kiemchung_congsuat_beta.png  (So sanh ly thuyet, P_prop va P_elec)
%   2) danhdoi_congsuat.png   (Bieu do danh doi chong gio - cong suat)
%
% Vi tri luu file: \analysis\ve_tonghop_congsuat.m

%% 1. XAC DINH DUONG DAN VA DOC BANG TONG HOP
this_dir = fileparts(mfilename('fullpath'));
if isempty(this_dir)
    root_dir = pwd;
else
    [~, folder_name] = fileparts(this_dir);
    if strcmpi(folder_name, 'analysis')
        root_dir = fileparts(this_dir);
    else
        root_dir = this_dir;
    end
end

res_dir     = fullfile(root_dir, 'results');
summary_csv = fullfile(res_dir, 'tonghop_congsuat_beta.csv');

if ~isfile(summary_csv)
    error(['Chua co file results/tonghop_congsuat_beta.csv. ', ...
           'Hay chay mo phong va goi luu_ketqua_lan_chay truoc!']);
end

T = readtable(summary_csv);
beta_deg  = T.beta_deg(:)';
P_elec_W  = T.P_elec_W(:)';
max_err_m = T.max_err_m(:)';

has_P_prop = ismember('P_prop_W', T.Properties.VariableNames) && ~all(isnan(T.P_prop_W));
if has_P_prop
    P_prop_W = T.P_prop_W(:)';
else
    P_prop_W = nan(size(beta_deg));
end

%% 2. KIEM TRA DIEU KIEN & TINH PHAN TRAM TANG CONG SUAT
idx0 = find(abs(beta_deg) < 1e-3, 1);
if isempty(idx0)
    error('Bang tong hop chua co moc chuan beta = 0 deg. Hay chay them goc beta = 0!');
end
if numel(beta_deg) < 2
    error('Can it nhat 2 goc beta khac nhau trong bang tong hop de ve do thi!');
end

dP_theory = (1 ./ cosd(beta_deg).^1.5 - 1) * 100;
dP_elec   = (P_elec_W / P_elec_W(idx0) - 1) * 100;

if has_P_prop
    dP_prop = (P_prop_W / P_prop_W(idx0) - 1) * 100;
    eta_pct = (P_prop_W ./ P_elec_W) * 100;
else
    dP_prop = nan(size(beta_deg));
    eta_pct = nan(size(beta_deg));
end

% In bang so lieu ra Command Window de doi chieu nhanh
fprintf('\n=== BANG TONG HOP CONG SUAT THEO GOC NGHIENG BETA ===\n');
fprintf('%8s | %10s | %10s | %9s | %10s | %10s | %10s\n', ...
    'Beta(deg)', 'P_prop(W)', 'P_elec(W)', 'Eta(%)', 'dP_lyth(%)', 'dP_prop(%)', 'dP_elec(%)');
fprintf('%s\n', repmat('-', 1, 82));
for k = 1:numel(beta_deg)
    fprintf('%+8g | %10.2f | %10.2f | %9.2f | %+10.2f | %+10.2f | %+10.2f\n', ...
        beta_deg(k), P_prop_W(k), P_elec_W(k), eta_pct(k), dP_theory(k), dP_prop(k), dP_elec(k));
end
fprintf('\n');

%% 3. KIEM CHUNG CONG SUAT CO KHI & TON HAO DIEN THEO BETA
figA = figure('Name', 'Kiem chung cong suat theo beta', 'Color', 'w', 'Position', [80, 120, 740, 460]);

plot(beta_deg, dP_theory, 'k--', 'LineWidth', 1.6, ...
    'DisplayName', 'Lý thuyết khí động: 1/cos^{1.5}(\beta) - 1');
hold on;

if has_P_prop
    plot(beta_deg, dP_prop, 'bo-', 'LineWidth', 1.6, 'MarkerSize', 6, 'MarkerFaceColor', [0.2 0.5 0.9], ...
        'DisplayName', 'Công suất cơ cánh quạt (\DeltaP_{prop})');
end

plot(beta_deg, dP_elec, 'rs-', 'LineWidth', 1.6, 'MarkerSize', 6, 'MarkerFaceColor', [0.9 0.25 0.25], ...
    'DisplayName', 'Công suất điện pin (\DeltaP_{elec})');

xline(0, ':', 'Color', [0.4 0.4 0.4], 'HandleVisibility', 'off');
xlabel('Góc nghiêng trục rotor \beta (độ)', 'FontSize', 11, 'FontWeight', 'bold');
ylabel('Mức tăng công suất so với \beta = 0^\circ (%)', 'FontSize', 11, 'FontWeight', 'bold');
title('So sánh mức tăng công suất cơ khí và công suất điện theo góc lắp \beta', 'FontSize', 12);
legend('Location', 'north', 'FontSize', 9.5);
xlim([min(beta_deg)-2, max(beta_deg)+2]);
grid on;

%% 4. BIEU DO DANH DOI LOI ICH CHONG GIO - CAI GIA CONG SUAT 
figB = figure('Name', 'Bieu do danh doi cong suat ', 'Color', 'w', 'Position', [850, 120, 740, 460]);

plot(dP_elec, max_err_m, '--', 'Color', [0.55 0.55 0.55], 'LineWidth', 1.2, 'HandleVisibility', 'off');
hold on;

idx_out = beta_deg < 0;
idx_in  = beta_deg > 0;

if any(idx_out)
    scatter(dP_elec(idx_out), max_err_m(idx_out), 65, [0.85 0.25 0.2], 'filled', ...
        'DisplayName', 'Nghiêng ra ngoài (\beta < 0)');
end
scatter(dP_elec(idx0), max_err_m(idx0), 85, [0.1 0.1 0.1], 'd', 'filled', ...
    'DisplayName', 'Không nghiêng (\beta = 0^\circ)');
if any(idx_in)
    scatter(dP_elec(idx_in), max_err_m(idx_in), 65, [0.15 0.45 0.85], 'filled', ...
        'DisplayName', 'Nghiêng vào trong (\beta > 0)');
end

dx_label = max(0.18, 0.025 * (max(dP_elec) - min(dP_elec)));
dy_span  = max(max_err_m) - min(max_err_m);
for k = 1:numel(beta_deg)
    offset_y = (-1)^(beta_deg(k) < 0) * 0.015 * dy_span;
    text(dP_elec(k) + dx_label, max_err_m(k) + offset_y, sprintf('%+g^\circ', beta_deg(k)), ...
        'FontSize', 9, 'FontWeight', 'bold', 'Color', [0.2 0.2 0.2]);
end

xlabel('Cái giá công suất điện tiêu thụ \DeltaP_{elec} (%)', 'FontSize', 11, 'FontWeight', 'bold');
ylabel('Độ lệch vị trí lớn nhất dưới gió ngang 3 m/s (m)', 'FontSize', 11, 'FontWeight', 'bold');
title('Đánh đổi giữa khả năng giữ vị trí khi có gió ngang và mức tiêu hao công suất', 'FontSize', 12);
legend('Location', 'best', 'FontSize', 9.5);
xlim([min(dP_elec) - 0.5, max(dP_elec) + 1.5]);
grid on;

%% 5. XUAT ANH 300 DPI VA FILE .FIG VAO THU MUC results/
exportgraphics(figA, fullfile(res_dir, 'kiemchung_congsuat_beta.png'), 'Resolution', 300);
savefig(figA, fullfile(res_dir, 'kiemchung_congsuat_beta.fig'));

exportgraphics(figB, fullfile(res_dir, 'hinh4_danhdoi_congsuat.png'), 'Resolution', 300);
savefig(figB, fullfile(res_dir, 'hinh4_danhdoi_congsuat.fig'));

fprintf('Da xuat thanh cong 2 do thi vao: %s\n', res_dir);
end

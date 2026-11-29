function luu_ketqua_lan_chay(beta_deg_override, auto_plot)
%% luu_ketqua_lan_chay.m
% Luu ket qua cua TUNG LAN CHAY mo phong Simulink vao thu muc results/
% va tu dong cap nhat bang tong hop 'results/tonghop_congsuat_beta.csv'
% de phuc vu truc tiep cho ham ve_tonghop_congsuat.m.
%
% Vi tri luu file:\analysis\luu_ketqua_lan_chay.m
%
% CACH DUNG 1 (Thu cong sau moi lan bam Run tren Simulink):
%   1) Doi goc nghieng Cfg.beta (vi du: Cfg.beta = [1 -1 1 -1]*deg2rad(10);)
%   2) Bam Run tren Simulink (quadgoclap.slx)
%   3) Go trong Command Window:  luu_ketqua_lan_chay
%      (Hoac truyen truc tiep goc beta: luu_ketqua_lan_chay(10))
%   4) Sau khi chay xong cac goc can khao sat, go:  ve_tonghop_congsuat
%
% CACH DUNG 2 (Tu dong 100% sau moi lan bam Run):
%   Mo quadgoclap.slx -> Modeling -> Model Settings (Ctrl+E) -> Callbacks -> StopFcn
%   Nhap dong lenh:  luu_ketqua_lan_chay;
%   Tu do ve sau, cu bam Run xong la ket qua tu dong duoc ghi nhan!

if nargin < 1
    beta_deg_override = [];
end
if nargin < 2
    auto_plot = false;
end

t_ss_ratio = 0.5; % Tinh cong suat trung binh tren 50% thoi gian sau (trang thai xac lap)

%% 1. XAC DINH THU MUC DU AN & THU MUC results/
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

res_dir = fullfile(root_dir, 'results');
if ~isfolder(res_dir)
    mkdir(res_dir);
end

%% 2. XAC DINH GOC BETA CUA LAN CHAY HIEN TAI
if ~isempty(beta_deg_override)
    beta_deg = round(double(beta_deg_override), 1);
elseif evalin('base', 'exist(''Cfg'', ''var'')')
    Cfg = evalin('base', 'Cfg');
    if isfield(Cfg, 'beta') && ~isempty(Cfg.beta)
        nz_idx = find(abs(Cfg.beta) > 1e-9, 1);
        if isempty(nz_idx)
            beta_deg = 0;
        else
            beta_deg = round(rad2deg(Cfg.beta(nz_idx)), 1);
        end
    else
        beta_deg = 0;
    end
else
    warning('Khong tim thay bien Cfg trong Workspace, mac dinh gan beta_deg = 0.');
    beta_deg = 0;
end

%% 3. TRICH XUAT DU LIEU TU BASE WORKSPACE (logsout / out / yout)
[t, X, Y, Z, Ubat, Ibat, Pelec_inst, Pprop_inst] = read_latest_sim_from_base();

% Xac dinh vung trang thai xac lap (nua sau thoi gian mo phong)
idx_ss = t >= (t(1) + t_ss_ratio * (t(end) - t(1)));
if ~any(idx_ss)
    idx_ss = true(size(t));
end

P_elec_avg = mean(Pelec_inst(idx_ss), 'omitnan');
if ~all(isnan(Pprop_inst))
    P_prop_avg = mean(Pprop_inst(idx_ss), 'omitnan');
else
    P_prop_avg = NaN;
end

% Do lech vi tri ngang lon nhat so voi vi tri ban dau (m)
max_err_val = max(hypot(X - X(1), Y - Y(1)));

%% 4. LUU FILE LOG CHI TIET CUA RIENG LAN CHAY NAY
if mod(beta_deg, 1) == 0
    beta_tag = sprintf('%+03ddeg', round(beta_deg));
else
    beta_tag = sprintf('%+05.1fdeg', beta_deg);
end

single_csv = fullfile(res_dir, sprintf('log_mophong_beta_%s.csv', beta_tag));
if ~isnan(P_prop_avg)
    T_single = table(t, X, Y, Z, Ubat, Ibat, Pelec_inst, Pprop_inst, ...
        'VariableNames', {'Time_s', 'X_m', 'Y_m', 'Z_m', 'Ubat_V', 'Ibat_A', 'P_elec_W', 'P_prop_W'});
else
    T_single = table(t, X, Y, Z, Ubat, Ibat, Pelec_inst, ...
        'VariableNames', {'Time_s', 'X_m', 'Y_m', 'Z_m', 'Ubat_V', 'Ibat_A', 'P_elec_W'});
end
writetable(T_single, single_csv);

%% 5. CAP NHAT (GHI DE NEU TRUNG GOC HOAC THEM MOI) VAO BANG TONG HOP
summary_csv = fullfile(res_dir, 'tonghop_congsuat_beta.csv');

if isfile(summary_csv)
    T_old = readtable(summary_csv);
    b_col = T_old.beta_deg(:);
    pe_col = T_old.P_elec_W(:);
    err_col = T_old.max_err_m(:);
    if ismember('P_prop_W', T_old.Properties.VariableNames)
        pp_col = T_old.P_prop_W(:);
    else
        pp_col = nan(size(b_col));
    end

    % Kiem tra xem goc beta nay da ton tai chua -> cap nhat lai dong do
    match_idx = find(abs(b_col - beta_deg) < 1e-3, 1);
    if ~isempty(match_idx)
        b_col(match_idx)   = beta_deg;
        pp_col(match_idx)  = P_prop_avg;
        pe_col(match_idx)  = P_elec_avg;
        err_col(match_idx) = max_err_val;
        action_str = 'Cap nhat lai';
    else
        b_col(end+1, 1)   = beta_deg;
        pp_col(end+1, 1)  = P_prop_avg;
        pe_col(end+1, 1)  = P_elec_avg;
        err_col(end+1, 1) = max_err_val;
        action_str = 'Them moi';
    end
else
    b_col   = beta_deg;
    pp_col  = P_prop_avg;
    pe_col  = P_elec_avg;
    err_col = max_err_val;
    action_str = 'Tao moi';
end

% Sap xep tang dan theo goc beta de do thi khong bi cheo duong
[b_col, order] = sort(b_col);
pp_col  = pp_col(order);
pe_col  = pe_col(order);
err_col = err_col(order);

if all(isnan(pp_col))
    T_summary = table(b_col, pe_col, err_col, ...
        'VariableNames', {'beta_deg', 'P_elec_W', 'max_err_m'});
else
    T_summary = table(b_col, pp_col, pe_col, err_col, ...
        'VariableNames', {'beta_deg', 'P_prop_W', 'P_elec_W', 'max_err_m'});
end
writetable(T_summary, summary_csv);

%% 6. IN THONG BAO TIEN DO & KIEM TRA DIEU KIEN VE DO THI
fprintf('\n[luu_ketqua_lan_chay] %s ket qua cho beta = %+g deg:\n', action_str, beta_deg);
fprintf('  -> P_elec trung binh = %.2f W | P_prop trung binh = %.2f W | Do lech max = %.3f m\n', ...
    P_elec_avg, P_prop_avg, max_err_val);
fprintf('  -> Cac goc beta da co trong bang tong hop (%d goc): [%s] deg\n', ...
    numel(b_col), strtrim(sprintf('%+g ', b_col)));

has_zero = any(abs(b_col) < 1e-3);
if ~has_zero
    fprintf('  [Luu y] Ban can chay them moc chuan beta = 0 deg truoc khi goi ve_tonghop_congsuat.\n\n');
elseif numel(b_col) < 2
    fprintf('  [Luu y] Da co moc beta = 0 deg. Hay chay them it nhat 1 goc beta khac roi go: ve_tonghop_congsuat\n\n');
else
    fprintf('  [San sang] Go ''ve_tonghop_congsuat'' trong Command Window bat cu luc nao de ve do thi!\n\n');
    if auto_plot && exist('ve_tonghop_congsuat', 'file') == 2
        ve_tonghop_congsuat();
    end
end
end

%% HAM PHU TRO: DOC DU LIEU MO PHONG TU BASE WORKSPACE
function [t, X, Y, Z, Ubat, Ibat, Pelec_inst, Pprop_inst] = read_latest_sim_from_base()
has_logs = evalin('base', 'exist(''logsout'', ''var'')');
has_out  = evalin('base', 'exist(''out'', ''var'')');
has_yout = evalin('base', 'exist(''yout'', ''var'') && exist(''tout'', ''var'')');

logs = [];
yout_mat = [];
tout_vec = [];

if has_logs
    logs = evalin('base', 'logsout');
end
if has_out
    out_obj = evalin('base', 'out');
    if isempty(logs) && (isprop(out_obj, 'logsout') || isfield(out_obj, 'logsout'))
        logs = out_obj.logsout;
    end
    if isprop(out_obj, 'yout') || isfield(out_obj, 'yout')
        yout_mat = out_obj.yout;
    end
    if isprop(out_obj, 'tout') || isfield(out_obj, 'tout')
        tout_vec = out_obj.tout(:);
    end
end
if has_yout
    if isempty(yout_mat), yout_mat = evalin('base', 'yout'); end
    if isempty(tout_vec)
        tout_vec = evalin('base', 'tout');
        tout_vec = tout_vec(:);
    end
end

if isempty(logs) && isempty(yout_mat)
    error('Chua tim thay du lieu mo phong (logsout hoac yout/tout) trong Workspace. Hay bam Run tren Simulink truoc!');
end

% Xac dinh vector thoi gian chuan t
if ~isempty(tout_vec)
    t = tout_vec;
elseif ~isempty(logs)
    names = logs.getElementNames;
    ts0 = logs.get(names{1}).Values;
    t = ts0.Time(:);
end

% 1) Vi tri X, Y, Z
Xe_mat = [];
if ~isempty(logs)
    Xe_mat = get_logged_nd(logs, {'Xe', 'Pos', 'Position'}, t);
end
if ~isempty(Xe_mat) && size(Xe_mat, 2) >= 3
    X = Xe_mat(:, 1);
    Y = Xe_mat(:, 2);
    Z = Xe_mat(:, 3);
elseif ~isempty(yout_mat) && size(yout_mat, 2) >= 12
    X = yout_mat(:, 10);
    Y = yout_mat(:, 11);
    Z = yout_mat(:, 12);
else
    error('Khong tim thay tin hieu vi tri Xe (hoac cot 10:12 cua yout).');
end

% 2) Dien ap Ubat, dong dien Ibat va cong suat dien Pelec
U_mat = [];
I_mat = [];
if ~isempty(logs)
    U_mat = get_logged_nd(logs, {'U_bat', 'Vbat'}, t);
    I_mat = get_logged_nd(logs, {'I_bat'}, t);
end

if ~isempty(U_mat) && ~isempty(I_mat)
    Ubat = U_mat(:, 1);
    Ibat = I_mat(:, 1);
    Pelec_inst = Ubat .* Ibat;
elseif ~isempty(yout_mat) && size(yout_mat, 2) >= 27
    % Du phong: lay kenh Pw (cot 27 cua yout) neu chua bat log Ubat, Ibat
    Ubat = nan(size(t));
    Ibat = nan(size(t));
    Pelec_inst = yout_mat(:, 27);
else
    error('Khong tim thay Ubat/Ibat trong logsout (hoac cot Pw trong yout). Hay bat Signal Logging cho Ubat va Ibat!');
end

% 3) Cong suat co tren truc canh quat P_prop (neu co)
Pprop_inst = nan(size(t));
if ~isempty(logs)
    Pprop_mat = get_logged_nd(logs, {'P_prop', 'Pprop', 'P_rotor'}, t);
    if ~isempty(Pprop_mat)
        Pprop_inst = sum(Pprop_mat, 2);
   
    end
end
end

function mat = get_logged_nd(logs, candidate_names, t_ref)
mat = [];
logged_names = logs.getElementNames;
for i = 1:numel(candidate_names)
    name = candidate_names{i};
    if any(strcmp(logged_names, name))
        ts = logs.get(name).Values;
        raw_data = squeeze(ts.Data);
        if size(raw_data, 1) ~= numel(ts.Time) && size(raw_data, 2) == numel(ts.Time)
            raw_data = raw_data.';
        end
        if numel(ts.Time) == numel(t_ref) && max(abs(ts.Time(:) - t_ref(:))) < 1e-9
            mat = double(raw_data);
        else
            mat = interp1(ts.Time(:), double(raw_data), t_ref(:), 'linear', 'extrap');
        end
        return;
    end
end
end

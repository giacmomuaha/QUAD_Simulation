function [Rotor, Info] = prop_fit(cfg)
% PROP_FIT  Từ datasheet cánh quạt -> bộ hệ số cho mô hình rotor.
%
%   [Rotor, Info] = prop_fit(cfg)
%
% TRƯỜNG BẮT BUỘC
%   cfg.D        đường kính cánh (m)
%   cfg.dyn      dữ liệu đo theo J ở vòng quay cố định. Một file, hoặc cell
%                nhiều file / ma trận. Cột: [J CT CP] hoặc [J CT CP eta].
%
% TRƯỜNG TÙY CHỌN (giá trị mặc định trong ngoặc)
%   cfg.name     tên cánh, để in và lưu ('')
%   cfg.static   dữ liệu tĩnh J = 0: file hoặc ma trận [RPM CT CP] ([])
%   cfg.dyn_rpm  vòng quay của từng bộ dyn; bỏ trống thì đọc từ tên file
%   cfg.n_hover  vòng quay dự kiến khi lơ lửng; chọn bộ dyn gần nhất làm
%                bộ tham chiếu ([] -> bộ đầu tiên)
%   cfg.nCT      bậc đa thức C_T (3)
%   cfg.nCQ      bậc đa thức C_Q (3)
%   cfg.w_static trọng số điểm tĩnh khi khớp (10)
%   cfg.Jmin     J nhỏ nhất cho phép, dùng lúc hạ độ cao (-0.15)
%   cfg.mass, cfg.N_rotor, cfg.rho   nếu có mass: ước lượng điểm lơ lửng
%   cfg.plot     vẽ đồ thị (true)
%   cfg.save     tên file .mat để lưu Rotor ('rotor_coef.mat'; '' = không lưu)
%
% KẾT QUẢ
%   Rotor : chỉ gồm số (dùng được làm tham số Simulink):
%           D, pCT, pCQ, pCP, Jmin, Jmax, n_ref, CT0_ref, CP0_ref, n_tab, kT_tab, kQ_tab
%   Info  : tên cánh, nguồn dữ liệu, kết quả kiểm tra, điểm lơ lửng
% Dùng rotor_coeffs(Rotor, J, n_rpm) để lấy C_T, C_Q, C_P tại bất kỳ J, n.

cfg = set_default(cfg, 'name', '');
cfg = set_default(cfg, 'static', []);
cfg = set_default(cfg, 'dyn_rpm', []);
cfg = set_default(cfg, 'n_hover', []);
cfg = set_default(cfg, 'nCT', 3);
cfg = set_default(cfg, 'nCQ', 3);
cfg = set_default(cfg, 'w_static', 10);
cfg = set_default(cfg, 'Jmin', -0.15);
cfg = set_default(cfg, 'mass', []);
cfg = set_default(cfg, 'N_rotor', 4);
cfg = set_default(cfg, 'rho', 1.225);
cfg = set_default(cfg, 'plot', true);
cfg = set_default(cfg, 'save', 'rotor_coef.mat');
if ~isfield(cfg, 'D') || ~isfield(cfg, 'dyn')
    error('prop_fit:cfg', 'Can cfg.D va cfg.dyn');
end
if ~iscell(cfg.dyn), cfg.dyn = {cfg.dyn}; end

%% 1. Đọc dữ liệu theo J
nset = numel(cfg.dyn);
dyn  = cell(1, nset);
rpm  = nan(1, nset);
for s = 1:nset
    [M, r] = prop_read_uiuc(cfg.dyn{s});
    if size(M, 2) < 3
        error('prop_fit:cols', 'Bo dyn %d can it nhat 3 cot [J CT CP]', s);
    end
    M = sortrows(M(:, 1:3), 1);
    dyn{s} = M;
    rpm(s) = r;
end
if ~isempty(cfg.dyn_rpm), rpm = cfg.dyn_rpm(:)'; end

%% 2. Đọc dữ liệu tĩnh
has_static = ~isempty(cfg.static);
if has_static
    S = prop_read_uiuc(cfg.static);
    S = sortrows(S(:, 1:3), 1);
end

%% 3. Chọn bộ tham chiếu
iref = 1;
if ~isempty(cfg.n_hover) && all(~isnan(rpm))
    [~, iref] = min(abs(rpm - cfg.n_hover));
end
J  = dyn{iref}(:, 1);
CT = dyn{iref}(:, 2);
CQ = dyn{iref}(:, 3)/(2*pi);                 % C_Q = C_P/(2*pi)
n_ref = rpm(iref);

%% 4. Điểm tĩnh tại đúng vòng quay của bộ tham chiếu
CT0 = NaN;  CP0 = NaN;
if has_static
    if isnan(n_ref)
        warning('prop_fit:rpm', 'Khong biet vong quay bo dyn: bo qua diem tinh.');
    else
        if n_ref < S(1,1) || n_ref > S(end,1)
            warning('prop_fit:range', 'n_ref = %g rpm nam ngoai bang tinh: dung gia tri bien.', n_ref);
        end
        nq  = min(max(n_ref, S(1,1)), S(end,1));
        CT0 = interp1(S(:,1), S(:,2), nq);
        CP0 = interp1(S(:,1), S(:,3), nq);
        w   = cfg.w_static;
        J   = [J;  zeros(w,1)];
        CT  = [CT; CT0*ones(w,1)];
        CQ  = [CQ; CP0/(2*pi)*ones(w,1)];
    end
end
if isnan(CT0)
    warning('prop_fit:nostatic', ['Khong co diem tinh: C_T0, C_Q0 la ngoai suy tu J >= %.3f. ' ...
        'Nen them cfg.static.'], min(dyn{iref}(:,1)));
end

%% 5. Khớp đa thức
pCT = polyfit(J, CT, cfg.nCT);
pCQ = polyfit(J, CQ, cfg.nCQ);
Jd  = dyn{iref}(:, 1);

% Jmax: không vượt dữ liệu, không vượt điểm C_T = 0
Jmax = max(Jd);
r = roots(pCT);
r = real(r(abs(imag(r)) < 1e-9 & real(r) > 0));
if ~isempty(r), Jmax = min(Jmax, min(r)); end

%% 6. Bảng hiệu chỉnh theo vòng quay
if has_static && ~isnan(CT0)
    n_tab  = S(:,1)';
    kT_tab = S(:,2)'/CT0;
    kQ_tab = S(:,3)'/CP0;
else
    nn = n_ref;  if isnan(nn), nn = 5000; end
    n_tab  = [nn-1 nn+1];
    kT_tab = [1 1];  kQ_tab = [1 1];
end

Rotor.D       = cfg.D;
Rotor.pCT     = pCT;
Rotor.pCQ     = pCQ;
Rotor.pCP     = 2*pi*pCQ;
Rotor.Jmin    = cfg.Jmin;
Rotor.Jmax    = Jmax;
Rotor.n_ref   = n_ref;
Rotor.CT0_ref = polyval(pCT, 0);
Rotor.CP0_ref = 2*pi*polyval(pCQ, 0);
Rotor.n_tab   = n_tab;
Rotor.kT_tab  = kT_tab;
Rotor.kQ_tab  = kQ_tab;
Info.name = cfg.name;
Info.src  = cfg.dyn;

%% 7. Kiểm tra bảo toàn năng lượng
Jg = linspace(Rotor.Jmin, Rotor.Jmax, 300);
[CTg, CQg, ~, etag] = rotor_coeffs(Rotor, Jg, n_ref_or(n_ref));
ok_CQ  = all(CQg > 0);
ok_eta = all(etag(CTg > 0) < 1);
if ~ok_CQ,  warning('prop_fit:CQ',  'C_Q <= 0 trong [Jmin, Jmax]: giam nCQ hoac thu hep J.'); end
if ~ok_eta, warning('prop_fit:eta', 'eta >= 1: da thuc vi pham bao toan nang luong.'); end
Info.check.CQ_positive = ok_CQ;
Info.check.eta_below_1 = ok_eta;

%% 8. Sai số khớp và kiểm chứng chéo với các bộ dyn khác
fprintf('\n=== %s  (D = %.4f m) ===\n', cfg.name, cfg.D);
fprintf('Bo tham chieu: %g rpm, J = %.3f..%.3f, %d diem\n', n_ref, min(Jd), max(Jd), numel(Jd));
for s = 1:nset
    M = dyn{s};
    ns = rpm(s);  if isnan(ns), ns = n_ref_or(n_ref); end
    [ct, cq] = rotor_coeffs(Rotor, M(:,1), ns*ones(size(M,1),1));
    eT = sqrt(mean((ct - M(:,2)).^2))/mean(abs(M(:,2)))*100;
    eQ = sqrt(mean((cq - M(:,3)/(2*pi)).^2))/mean(M(:,3)/(2*pi))*100;
    tag = '';  if s == iref, tag = '  <- tham chieu'; end
    fprintf('  bo %d (%g rpm): sai so RMS C_T %.1f %%, C_Q %.1f %%%s\n', s, rpm(s), eT, eQ, tag);
end
fprintf('C_T0 = %.4f, C_P0 = %.4f tai %g rpm', Rotor.CT0_ref, Rotor.CP0_ref, n_ref);
if isnan(CT0), fprintf('  (NGOAI SUY)'); end
fprintf('\neta max = %.3f; kiem tra C_Q>0: %d, eta<1: %d\n', max(etag), ok_CQ, ok_eta);
fprintf('Rotor.pCT = [%s];\n', strtrim(sprintf('%.6g ', pCT)));
fprintf('Rotor.pCQ = [%s];\n', strtrim(sprintf('%.6g ', pCQ)));
fprintf('Rotor.Jmin = %.2f;  Rotor.Jmax = %.3f;\n', Rotor.Jmin, Rotor.Jmax);

%% 9. Ước lượng điểm lơ lửng
if ~isempty(cfg.mass)
    T = cfg.mass*9.81/cfg.N_rotor;
    n = 60*sqrt(T/(cfg.rho*cfg.D^4*Rotor.CT0_ref));       % rpm, lần đoán đầu
    for it = 1:30
        ct0 = rotor_coeffs(Rotor, 0, n);
        n = 60*sqrt(T/(cfg.rho*cfg.D^4*ct0));
    end
    [ct0, cq0] = rotor_coeffs(Rotor, 0, n);
    Q  = cq0*cfg.rho*(n/60)^2*cfg.D^5;
    Ps = Q*2*pi*n/60;
    Info.hover = struct('rpm', n, 'T', T, 'Q', Q, 'P_shaft', Ps);
    fprintf('Lo lung (%.2f kg, %d rotor): %.0f rpm, T = %.3f N, Q = %.4f N.m, P truc = %.1f W/rotor\n', ...
        cfg.mass, cfg.N_rotor, n, T, Q, Ps);
    if n < n_tab(1) || n > n_tab(end)
        warning('prop_fit:hover', 'Vong quay lo lung nam ngoai bang tinh: he so k dang bi giu o bien.');
    end
end

%% 10. Lưu và vẽ
if ~isempty(cfg.save)
    save(cfg.save, 'Rotor', 'Info');
    fprintf('Da luu: %s\n', cfg.save);
end
if cfg.plot
    plot_fit(Rotor, cfg.name, dyn, rpm, iref, has_static && ~isnan(CT0), n_ref);
end
end

% ---------------------------------------------------------------------
function n = n_ref_or(n)
if isnan(n), n = 5000; end
end

function cfg = set_default(cfg, f, v)
if ~isfield(cfg, f)
    cfg.(f) = v;
end
end

function plot_fit(Rotor, name, dyn, rpm, iref, has_static, n_ref) %#ok<INUSL>
figure('Name', ['Canh quat ' name], 'Color', 'w');
Jg = linspace(Rotor.Jmin, Rotor.Jmax, 200);
n0 = n_ref_or(n_ref);
[CTg, CQg, ~, etag] = rotor_coeffs(Rotor, Jg, n0*ones(size(Jg)));
lab = cell(1, numel(dyn));
for s = 1:numel(dyn), lab{s} = sprintf('Do %g rpm', rpm(s)); end

subplot(2,2,1); hold on; grid on;
for s = 1:numel(dyn), plot(dyn{s}(:,1), dyn{s}(:,2), 'o', 'MarkerSize', 4); end
plot(Jg, CTg, 'k-', 'LineWidth', 1.5);
if has_static, plot(0, Rotor.CT0_ref, 'ks', 'MarkerFaceColor', 'k'); end
xlabel('J'); ylabel('C_T'); title(sprintf('C_T (duong: %g rpm)', n0));
legend([lab, {'Khop'}], 'Location', 'southwest');

subplot(2,2,2); hold on; grid on;
for s = 1:numel(dyn), plot(dyn{s}(:,1), dyn{s}(:,3)/(2*pi), 'o', 'MarkerSize', 4); end
plot(Jg, CQg, 'k-', 'LineWidth', 1.5);
xlabel('J'); ylabel('C_Q = C_P/2\pi'); title('C_Q');

subplot(2,2,3); hold on; grid on;
for s = 1:numel(dyn)
    M = dyn{s};
    plot(M(:,1), M(:,1).*M(:,2)./M(:,3), 'o', 'MarkerSize', 4);
end
k = Jg > 0;
plot(Jg(k), etag(k), 'k-', 'LineWidth', 1.5);
xlabel('J'); ylabel('\eta'); title('\eta = J C_T / C_P');

subplot(2,2,4); hold on; grid on;
plot(Rotor.n_tab, Rotor.kT_tab, 'b.-', Rotor.n_tab, Rotor.kQ_tab, 'r.-');
xlabel('Vong quay (rpm)'); ylabel('k'); legend('k_T', 'k_Q', 'Location', 'southeast');
title('Hieu chinh theo vong quay');
end

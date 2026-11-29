% RUN_PROP_FIT  Ví dụ: nhập datasheet cánh quạt -> hệ số cho mô hình rotor.
% Đổi cánh: tải file của cánh mới từ UIUC vào thư mục data/, sửa mục 1, chạy lại.
clear; clc;
addpath(fileparts(mfilename('fullpath')));

%% 1. Khai báo cánh quạt
cfg.name    = 'APC 10x4.7 SF';
cfg.D       = 10*0.0254;                                   % m (inch -> m)
cfg.dyn     = {'data/apcsf_10x4.7_kt0837_5018.txt'};       % có thể thêm nhiều file
cfg.static  = 'data/apcsf_10x4.7_static_kt0835.txt';       % [] nếu không có
cfg.n_hover = 4200;        % rpm dự kiến; chọn bộ dyn gần nhất làm tham chiếu
cfg.nCT     = 3;
cfg.nCQ     = 3;

%% 2. Phần cứng (để ước lượng điểm lơ lửng; bỏ trống mass nếu không cần)
cfg.mass    = 1.20;        % kg
cfg.N_rotor = 4;

%% 3. Khớp, kiểm tra, lưu rotor_coef.mat, vẽ đồ thị
[Rotor, Info] = prop_fit(cfg);

%% 4. Lấy hệ số tại bất kỳ J và vòng quay
J = [0 0.1 0.2 0.3 0.4 0.5];
[CT, CQ, CP, eta] = rotor_coeffs(Rotor, J, 4200*ones(size(J)));
fprintf('%6s %8s %9s %8s %6s\n', 'J', 'CT', 'CQ', 'CP', 'eta');
fprintf('%6.2f %8.4f %9.5f %8.4f %6.3f\n', [J; CT; CQ; CP; eta]);

% Nhập tay thay cho file (ví dụ):
%   cfg.dyn    = {[0.115 0.1077 0.0476; 0.143 0.1038 0.0472; ...]};   % [J CT CP]
%   cfg.dyn_rpm = 5018;
%   cfg.static = [4029 0.1158 0.0466; 4319 0.1177 0.0474; ...];      % [RPM CT CP]


function G = quad_geometry(Cfg, kappa)
% Dựng arm, RD, ma trận hiệu quả B và bộ trộn Mix từ cấu hình.
eu = [0 0 -1];
G.arm = zeros(4,3);  G.RD = zeros(4,3);
for i = 1:4
    er = [cos(Cfg.chi(i))  sin(Cfg.chi(i)) 0];
    et = [-sin(Cfg.chi(i)) cos(Cfg.chi(i)) 0];
    b = Cfg.beta(i);  a = Cfg.alpha(i);
    G.arm(i,:) = Cfg.r(i)*er + [0 0 Cfg.h(i)];
    G.RD(i,:)  = cos(a)*(cos(b)*eu - sin(b)*er) - Cfg.TD(i)*sin(a)*et;
end
G.B = effectiveness(G.arm, G.RD, Cfg.TD, kappa);
RD0 = repmat(eu, 4, 1);                % hình học tham chiếu: beta = alpha = 0
B0  = effectiveness(G.arm, RD0, Cfg.TD, kappa);
M0  = pinv(B0([4 5 6 3], :));          % cột: [Mx My Mz Fz]
sc  = max(abs(M0), [], 1);             % chuẩn hóa từng cột
M0(:,4) = -M0(:,4);                    % Fz âm là hướng lên
switch Cfg.mix_mode
    case 'co_dinh', G.Mix = M0 ./ sc;
    case 'bu'
        M = pinv(G.B([4 5 6 3], :));  M(:,4) = -M(:,4);
        G.Mix = M ./ sc;
end
res = G.B * ones(4,1);                 % lơ lửng 4 lực bằng nhau không được dư lực ngang, mô-men
if norm(res([1 2 4 5])) > 1e-6*abs(res(3))
    warning('Cau hinh khong doi xung: can trim rieng tung rotor.');
end
G.beta_eff = acos(mean(-G.RD(:,3)));   % góc nghiêng hiệu dụng cho trim_hover
end

function B = effectiveness(arm, RD, TD, kappa)
B = zeros(6,4);
for i = 1:4
    B(:,i) = [RD(i,:)'; cross(arm(i,:), RD(i,:))' + TD(i)*kappa*RD(i,:)'];
end
end
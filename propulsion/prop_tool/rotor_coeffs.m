function [CT, CQ, CP, eta] = rotor_coeffs(Rotor, J, n_rpm)
%#codegen
% ROTOR_COEFFS  Hệ số của cánh quạt tại hệ số tiến J và vòng quay n_rpm.
%   CT(J,n) = polyval(pCT, J) * kT(n)
%   CQ(J,n) = polyval(pCQ, J) * kQ(n)
%   CP      = 2*pi*CQ          (vì P = 2*pi*n*Q)
%   eta     = J*CT/CP          (bằng 0 khi J <= 0)
%   J và n_rpm có thể là vô hướng hoặc mảng cùng kích thước.
%   J được kẹp trong [Rotor.Jmin, Rotor.Jmax]; n ngoài dải bảng được giữ ở giá trị biên.

Jc = min(max(J, Rotor.Jmin), Rotor.Jmax);
nc = min(max(n_rpm, Rotor.n_tab(1)), Rotor.n_tab(end));

kT = interp1(Rotor.n_tab, Rotor.kT_tab, nc, 'linear');
kQ = interp1(Rotor.n_tab, Rotor.kQ_tab, nc, 'linear');

CT  = polyval(Rotor.pCT, Jc) .* kT;
CQ  = polyval(Rotor.pCQ, Jc) .* kQ;
CP  = 2*pi*CQ;
eta = zeros(size(CT));
k = Jc > 0;
eta(k) = Jc(k).*CT(k)./CP(k);
end

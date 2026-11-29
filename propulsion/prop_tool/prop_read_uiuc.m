function [M, rpm] = prop_read_uiuc(src)
% PROP_READ_UIUC  Đọc một bảng số liệu cánh quạt.
%   src có thể là:
%     - đường dẫn file .txt kiểu UIUC (dòng tiêu đề chữ, sau đó là các cột số)
%     - một ma trận số đã nhập sẵn
%   M   : ma trận số (mỗi hàng một điểm đo)
%   rpm : vòng quay đọc từ tên file dạng ..._5018.txt (NaN nếu không có)

rpm = NaN;
if isnumeric(src)
    M = src;
    return
end

fid = fopen(src, 'r');
if fid < 0
    error('prop_read_uiuc:file', 'Khong mo duoc file: %s', src);
end
M = [];
while true
    line = fgetl(fid);
    if ~ischar(line), break; end
    v = sscanf(line, '%f')';
    if isempty(v), continue; end              % bỏ dòng tiêu đề / dòng trống
    if ~isempty(M) && numel(v) ~= size(M, 2)
        continue                                % bỏ dòng hỏng cột
    end
    M = [M; v]; %#ok<AGROW>
end
fclose(fid);
if isempty(M)
    error('prop_read_uiuc:empty', 'File khong co so lieu: %s', src);
end

% Vòng quay trong tên file UIUC: apcsf_10x4.7_kt0837_5018.txt -> 5018
[~, name] = fileparts(src);
tok = regexp(name, '_(\d{3,5})$', 'tokens', 'once');
if ~isempty(tok)
    rpm = str2double(tok{1});
end
end

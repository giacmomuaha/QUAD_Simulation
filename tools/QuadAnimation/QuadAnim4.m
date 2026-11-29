root = fileparts(mfilename('fullpath'));
function varargout = QuadAnim4(varargin)
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @QuadAnim4_OpeningFcn, ...
                   'gui_OutputFcn',  @QuadAnim4_OutputFcn, ...
                   'gui_LayoutFcn',  [] , ...
                   'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end
if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end

% --- Executes just before QuadAnim4 is made visible.
function QuadAnim4_OpeningFcn(hObject, eventdata, handles, varargin)
handles.output = hObject;
guidata(hObject, handles);
handles.AZval = get(handles.AZslider,'Value')*360; 
handles.ELval = get(handles.ELslider,'Value')*90;  
handles.j     = 1;   
handles.skipFlag = 0;
movegui('center')

% ÉP CỐ ĐỊNH TỈ LỆ VÀ VỊ TRÍ KHUNG VẼ MÔ PHỎNG (TRÁNH BỊ TỰ ĐỘNG RESET)
set(handles.axes1, 'Units', 'normalized');
set(handles.axes1, 'ActivePositionProperty', 'position');
set(handles.axes1, 'Position', [0.28 0.30 0.44 0.46]);

% Lấy dữ liệu từ workspace
A = evalin('base', 'yout');
X = A(:,10); Y = A(:,11); Z = -A(:,12); % NED -> ENU (-Z hướng lên)
minX = min(X); maxX = max(X);
minY = min(Y); maxY = max(Y);
minZ = min(Z); maxZ = max(Z);
spanX = maxX - minX;
spanY = maxY - minY;
spanZ = maxZ - minZ;
maxSpan = max([spanX, spanY, spanZ]);
if maxSpan == 0, maxSpan = 1; end
margin = maxSpan * 0.08;
halfRange = maxSpan / 2 + margin;
midX = (minX + maxX) / 2;
midY = (minY + maxY) / 2;
xLimits = [midX - halfRange, midX + halfRange];
yLimits = [midY - halfRange, midY + halfRange];
zLimits = [min([0, minZ - margin]), max([1, maxZ + margin])];

% Kích thước Quadcopter
QUAD_SCALE = maxSpan * 0.05;
if QUAD_SCALE < 0.5, QUAD_SCALE = 0.5; end
handles.QUAD_SCALE = QUAD_SCALE;
r = .5*QUAD_SCALE; d = 1.25*QUAD_SCALE; h = .25*QUAD_SCALE; 
a = 1*QUAD_SCALE;  b = 1*QUAD_SCALE;    c = 0.2*QUAD_SCALE;     
handles.geom = struct('r',r,'d',d,'h',h,'a',a,'b',b,'c',c);

N = [ d  0 -h].';
E = [ 0  d -h].';
W = [ 0 -d -h].';
S = [-d  0 -h].';
Nr = circlePoints(N, r, 20); Nr = [Nr Nr(:,1)];
Er = circlePoints(E, r, 20); Er = [Er Er(:,1)];
Wr = circlePoints(W, r, 20); Wr = [Wr Wr(:,1)];
Sr = circlePoints(S, r, 20); Sr = [Sr Sr(:,1)];
mN = [ d, d;  0, 0; -h, 0];
mE = [ 0, 0;  d, d; -h, 0];
mW = [ 0, 0; -d,-d; -h, 0];
mS = [-d,-d;  0, 0; -h, 0];
bNS = [ d, -d; 0,  0; 0,  0];
bEW = [ 0,  0; d, -d; 0,  0];

Top = [ a/2,   0,-a/2,   0;
          0, b/2,   0,-b/2;
       -c/2,-c/2,-c/2,-c/2];
Bot = [ a/2,   0,-a/2,   0;
          0, b/2,   0,-b/2;
        c/2, c/2, c/2, c/2];
NEB = [ a/2, a/2,   0,   0;
          0,   0, b/2, b/2;
       -c/2, c/2, c/2,-c/2];
NWB = [ a/2, a/2,   0,   0;
          0,   0,-b/2,-b/2;
       -c/2, c/2, c/2,-c/2];
SEB = -NWB;
SWB = -NEB;

if (~evalin('base','0')) % Cấu hình chữ X
    Rz = [ sqrt(2)/2, sqrt(2)/2, 0;
          -sqrt(2)/2, sqrt(2)/2, 0;
                   0,          0, 1];
    Nr = Rz*Nr; Er = Rz*Er; Wr = Rz*Wr; Sr = Rz*Sr;
    mN = Rz*mN; mE = Rz*mE; mW = Rz*mW; mS = Rz*mS;
    bNS = Rz*bNS; bEW = Rz*bEW;
    Top = Rz*Top; Bot = Rz*Bot;
    NEB = Rz*NEB; NWB = Rz*NWB; SWB = Rz*SWB; SEB = Rz*SEB;
end

handles.baseGeom.Nr = Nr; handles.baseGeom.Er = Er;
handles.baseGeom.Wr = Wr; handles.baseGeom.Sr = Sr;
handles.baseGeom.mN = mN; handles.baseGeom.mE = mE;
handles.baseGeom.mW = mW; handles.baseGeom.mS = mS;
handles.baseGeom.bNS = bNS; handles.baseGeom.bEW = bEW;
handles.baseGeom.Top = Top; handles.baseGeom.Bot = Bot;
handles.baseGeom.NEB = NEB; handles.baseGeom.NWB = NWB;
handles.baseGeom.SWB = SWB; handles.baseGeom.SEB = SEB;

phi = A(1,4); the = A(1,5); psi_inv = -A(1,6);
R = [cos(psi_inv)*cos(the) cos(psi_inv)*sin(the)*sin(phi)-sin(psi_inv)*cos(phi) cos(psi_inv)*sin(the)*cos(phi)+sin(psi_inv)*sin(phi);
     sin(psi_inv)*cos(the) sin(psi_inv)*sin(the)*sin(phi)+cos(psi_inv)*cos(phi) sin(psi_inv)*sin(the)*cos(phi)-cos(psi_inv)*sin(phi);
     -sin(the)             cos(the)*sin(phi)                                cos(the)*cos(phi)];
Rplot = R;
Rplot(3,:) = -Rplot(3,:);
pos0 = [X(1); Y(1); Z(1)];

vecScale = 2.5 * QUAD_SCALE;
U = A(:,7); V = A(:,8); W = A(:,9);
MvMax = max(sqrt(U.^2+V.^2+W.^2)); if MvMax==0, MvMax = 1; end
Vb = (vecScale / MvMax) * [U, V, W].';
Vi0 = Rplot*Vb(:,1);

P = A(:,1); Q = A(:,2); Rw = A(:,3);
MombMax = max(sqrt(P.^2+Q.^2+Rw.^2)); if MombMax==0, MombMax = 1; end
omb = (vecScale / MombMax) * [P, Q, Rw].';
omi0 = Rplot*omb(:,1);

axes(handles.axes1)
cla(handles.axes1)
hold on
handles.hGround = fill3([xLimits(1) xLimits(2) xLimits(2) xLimits(1)],...
                         [yLimits(1) yLimits(1) yLimits(2) yLimits(2)],...
                         [0 0 0 0], 'g');
alpha(handles.hGround, 0.25);

handles.hTrail = plot3(X(1), Y(1), Z(1), 'Color',[0 0.4 0.8], 'LineWidth', 1.5);

X_end = X(end); Y_end = Y(end); Z_end = Z(end);
handles.hEndPosMarker = plot3(X_end, Y_end, Z_end, 'ro', 'MarkerFaceColor', 'r', 'MarkerSize', 8, 'LineWidth', 1.5);

NrR = Rplot*Nr + pos0; ErR = Rplot*Er + pos0; WrR = Rplot*Wr + pos0; SrR = Rplot*Sr + pos0;
mNr = Rplot*mN + pos0; mEr = Rplot*mE + pos0; mWr = Rplot*mW + pos0; mSr = Rplot*mS + pos0;
bNSR = Rplot*bNS + pos0; bEWR = Rplot*bEW + pos0;
TopR = Rplot*Top + pos0; BotR = Rplot*Bot + pos0;
NEBR = Rplot*NEB + pos0; NWBR = Rplot*NWB + pos0; SWBR = Rplot*SWB + pos0; SEBR = Rplot*SEB + pos0;

handles.hArmNS = plot3(bNSR(1,:),bNSR(2,:),bNSR(3,:),'b','LineWidth',3);
handles.hArmEW = plot3(bEWR(1,:),bEWR(2,:),bEWR(3,:),'b','LineWidth',3);
handles.hMotN  = plot3(mNr(1,:),mNr(2,:),mNr(3,:),'k','LineWidth',4);
handles.hMotE  = plot3(mEr(1,:),mEr(2,:),mEr(3,:),'k','LineWidth',4);
handles.hMotW  = plot3(mWr(1,:),mWr(2,:),mWr(3,:),'k','LineWidth',4);
handles.hMotS  = plot3(mSr(1,:),mSr(2,:),mSr(3,:),'k','LineWidth',4);
handles.hRotN  = plot3(NrR(1,:),NrR(2,:),NrR(3,:),'g');
handles.hRotE  = plot3(ErR(1,:),ErR(2,:),ErR(3,:),'k');
handles.hRotW  = plot3(WrR(1,:),WrR(2,:),WrR(3,:),'k');
handles.hRotS  = plot3(SrR(1,:),SrR(2,:),SrR(3,:),'g');

grey = [0.5 0.5 0.5];
handles.hTop = fill3(TopR(1,:),TopR(2,:),TopR(3,:),'r'); alpha(handles.hTop,0.8);
handles.hBot = fill3(BotR(1,:),BotR(2,:),BotR(3,:),'g'); alpha(handles.hBot,0.8);
handles.hNE  = fill3(NEBR(1,:),NEBR(2,:),NEBR(3,:),'c'); alpha(handles.hNE,0.8);
handles.hNW  = fill3(NWBR(1,:),NWBR(2,:),NWBR(3,:),grey); alpha(handles.hNW,0.8);
handles.hSW  = fill3(SWBR(1,:),SWBR(2,:),SWBR(3,:),grey); alpha(handles.hSW,0.8);
handles.hSE  = fill3(SEBR(1,:),SEBR(2,:),SEBR(3,:),grey); alpha(handles.hSE,0.8);

handles.hOmega = quiver3(pos0(1),pos0(2),pos0(3),omi0(1),omi0(2),omi0(3),'r','LineWidth',2,'MaxHeadSize',0.8);
handles.hVel   = quiver3(pos0(1),pos0(2),pos0(3),Vi0(1),Vi0(2),Vi0(3),'k','LineWidth',2,'MaxHeadSize',0.8);

xlim(handles.axes1, xLimits);
ylim(handles.axes1, yLimits);
zlim(handles.axes1, zLimits);
xlabel(handles.axes1, 'X (m)', 'FontWeight','bold', 'FontSize',10);
ylabel(handles.axes1, 'Y (m)', 'FontWeight','bold', 'FontSize',10);
zlabel(handles.axes1, 'Z (m)', 'FontWeight','bold', 'FontSize',10);
daspect([1 1 1]); 
grid(handles.axes1, 'on');
box(handles.axes1, 'on');
set(handles.axes1, 'BoxStyle', 'full');
view(handles.AZval,handles.ELval)
hold off

if isfield(handles,'axes2')
    set(handles.axes2,'Visible','off')
    cla(handles.axes2)
end

% ÁP DỤNG FIX LAYOUT VÀ TỈ LỆ
layoutFix(hObject, handles);
handles = guidata(hObject);
handles.output = hObject;
guidata(hObject, handles);

function layoutFix(hObject, handles)
try
    % ĐẶT MỌI COMPONENT VỀ UNITS NORMALIZED
    set(handles.figure1, 'Units', 'normalized');
    set(handles.axes1, 'Units', 'normalized');
    set(handles.axes1, 'ActivePositionProperty', 'position');
    
    if isfield(handles, 'ELslider'), set(handles.ELslider, 'Units', 'normalized'); end
    if isfield(handles, 'AZslider'), set(handles.AZslider, 'Units', 'normalized'); end

    % 1. XÓA DÒNG CHỮ CŨ VÀ BẢNG DƯ THỪA
    hTexts = findobj(hObject, 'Type', 'uicontrol', 'Style', 'text');
    for k = 1:length(hTexts)
        if isgraphics(hTexts(k))
            str = get(hTexts(k), 'String');
            if (ischar(str) && (contains(str, 'Black Vector') || contains(str, 'Red Vector'))) || ...
               (iscell(str) && any(contains(str, 'Black Vector') | contains(str, 'Red Vector')))
                delete(hTexts(k));
            end
        end
    end
    
    for k = 1:length(hTexts)
        if isgraphics(hTexts(k))
            str = get(hTexts(k), 'String');
            if (ischar(str) && contains(str, 'Vị trí đích')) || (iscell(str) && any(contains(str, 'Vị trí đích')))
                if ~isfield(handles, 'txtFinalPos') || hTexts(k) ~= handles.txtFinalPos
                    set(hTexts(k), 'Visible', 'off');
                end
            end
        end
    end
    
    % TIÊU ĐỀ CHÍNH
    hAtt = findobj(hObject, 'Style', 'text', 'String', 'Attitude');
    hPos = findobj(hObject, 'Style', 'text', 'String', 'Position');
    if ~isempty(hAtt)
        set(hAtt(1), 'Units', 'normalized', 'String', 'Attitude + Position', ...
                     'Position', [0.30 0.92 0.40 0.05], 'HorizontalAlignment', 'center', 'FontSize', 12, 'FontWeight', 'bold');
    end
    if ~isempty(hPos)
        set(hPos(1), 'Visible', 'off');
    end
    
    % 2. VỊ TRÍ AXES1 (NÂNG CAO ĐỂ DÀNH KHOẢNG TRỐNG CHO CHỮ X)
    % [Left, Bottom, Width, Height] -> Bottom = 0.30 giúp chữ X hiển thị rõ ràng
    set(handles.axes1, 'Position', [0.28 0.30 0.44 0.46]);
    
    % NHÃN TRỤC
    xlabel(handles.axes1, 'X (m)', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(handles.axes1, 'Y (m)', 'FontWeight', 'bold', 'FontSize', 10);
    zlabel(handles.axes1, 'Z (m)', 'FontWeight', 'bold', 'FontSize', 10);
    
    % 3. THANH TRƯỢT AZSLIDER (ĐẶT SÁT MÉP DƯỚI DƯỚI BÙ)
    if isfield(handles, 'ELslider')
        set(handles.ELslider, 'Position', [0.03 0.22 0.02 0.35]); 
    end
    if isfield(handles, 'AZslider')
        set(handles.AZslider, 'Position', [0.26 0.01 0.48 0.025]);
    end
    
    % 4. BẢNG THÔNG TIN VỊ TRÍ ĐÍCH
    panelBgColor = [0.94 0.94 0.94];
    
    if ~isfield(handles, 'pnlFinalPos') || ~isgraphics(handles.pnlFinalPos)
        A = evalin('base', 'yout');
        X_end = A(end,10); Y_end = A(end,11); Z_end = -A(end,12);
        
        handles.pnlFinalPos = uipanel('Parent', handles.figure1, ...
            'Title', 'Vị trí đích (cuối)', 'FontWeight', 'bold', 'FontSize', 9, ...
            'Units', 'normalized', 'Position', [0.02 0.76 0.20 0.17], ...
            'BackgroundColor', panelBgColor, ...
            'HighlightColor', [0.75 0.75 0.75]);
            
        handles.txtFinalPos = uicontrol('Parent', handles.pnlFinalPos, ...
            'Style', 'text', 'Units', 'normalized', ...
            'Position', [0.08 0.08 0.84 0.84], ...
            'String', sprintf('X = %.2f m\nY = %.2f m\nZ = %.2f m', X_end, Y_end, Z_end), ...
            'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'FontSize', 10, ...
            'BackgroundColor', panelBgColor);
    else
        set(handles.pnlFinalPos, 'Position', [0.02 0.76 0.20 0.17], 'BackgroundColor', panelBgColor);
        if isfield(handles, 'txtFinalPos') && isgraphics(handles.txtFinalPos)
            set(handles.txtFinalPos, 'BackgroundColor', panelBgColor);
        end
    end
    uistack(handles.pnlFinalPos, 'top');
    
    guidata(hObject, handles);
catch ME
    
end

function varargout = QuadAnim4_OutputFcn(hObject, eventdata, handles)
varargout{1} = handles.output;

function startStop_Callback(hObject, eventdata, handles)
plotAnim(hObject, handles)

function ELslider_Callback(hObject, eventdata, handles)
handles.ELval = get(hObject,'Value')*90;
handles.AZval = get(handles.AZslider,'Value')*360;
view(handles.axes1,handles.AZval,handles.ELval);
drawnow
guidata(hObject,handles)

function ELslider_CreateFcn(hObject, eventdata, handles)
if isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor',[.9 .9 .9]);
end

function AZslider_Callback(hObject, eventdata, handles)
handles.AZval = get(handles.AZslider,'Value')*360;
handles.ELval = get(handles.ELslider,'Value')*90;
view(handles.axes1,handles.AZval,handles.ELval);
drawnow
guidata(hObject,handles);

function AZslider_CreateFcn(hObject, eventdata, handles)
if isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor',[.9 .9 .9]);
end

function axes1_CreateFcn(hObject, eventdata, handles)

function points = circlePoints(center, radius, numberOfPoints)
c = center.';
r = radius;
n = numberOfPoints;
th = (0:n-1)'/n*2*pi;
x = r*cos(th) + c(1);
y = r*sin(th) + c(2);
points = [x,y].';
if length(c) > 2
    z = ones(size(x))*c(3);
    points = [x, y, z].';
end

function frameSkips_Callback(hObject, eventdata, handles)
handles.frameSkipVal = str2double(get(hObject,'String'));
guidata(hObject,handles);

function frameSkips_CreateFcn(hObject, eventdata, handles)
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end
handles.frameSkipVal = str2double(get(hObject,'String'));
guidata(hObject,handles);

function plotAnim(button, handles)
hObject = button;
mode = get(hObject,'String');
handles = guidata(gcbo);
j = handles.j;
if strcmp(mode,'Start')
    set(hObject,'String','Stop')
    guidata(hObject,handles)
    
    A = evalin('base', 'yout');
    tout = evalin('base', 'tout');
    frameSkipVal = str2double(get(handles.frameSkips,'String'))+1;
    
    Nr = handles.baseGeom.Nr; Er = handles.baseGeom.Er;
    Wr = handles.baseGeom.Wr; Sr = handles.baseGeom.Sr;
    mN = handles.baseGeom.mN; mE = handles.baseGeom.mE;
    mW = handles.baseGeom.mW; mS = handles.baseGeom.mS;
    bNS = handles.baseGeom.bNS; bEW = handles.baseGeom.bEW;
    Top = handles.baseGeom.Top; Bot = handles.baseGeom.Bot;
    NEB = handles.baseGeom.NEB; NWB = handles.baseGeom.NWB;
    SWB = handles.baseGeom.SWB; SEB = handles.baseGeom.SEB;
    
    vecScale = 2.5 * handles.QUAD_SCALE;
    
    U = A(:,7); V = A(:,8); W = A(:,9);
    MvMax = max(sqrt(U.^2+V.^2+W.^2)); if MvMax==0, MvMax=1; end
    Vb = (vecScale / MvMax) * [U, V, W].';
    
    P = A(:,1); Q = A(:,2); Rw = A(:,3);
    MombMax = max(sqrt(P.^2+Q.^2+Rw.^2)); if MombMax==0, MombMax=1; end
    omb = (vecScale / MombMax) * [P, Q, Rw].';
    
    phi = A(:,4); the = A(:,5); psi = A(:,6);
    X = A(:,10); Y = A(:,11); Z = -A(:,12); 
    
    minX = min(X); maxX = max(X);
    minY = min(Y); maxY = max(Y);
    minZ = min(Z); maxZ = max(Z);
    spanX = maxX - minX;
    spanY = maxY - minY;
    spanZ = maxZ - minZ;
    maxSpan = max([spanX, spanY, spanZ]);
    if maxSpan == 0, maxSpan = 1; end
    
    margin = maxSpan * 0.08;
    halfRange = maxSpan / 2 + margin;
    midX = (minX + maxX) / 2;
    midY = (minY + maxY) / 2;
    xLimits = [midX - halfRange, midX + halfRange];
    yLimits = [midY - halfRange, midY + halfRange];
    zLimits = [min([0, minZ - margin]), max([1, maxZ + margin])];
    
    R = cell(length(A),1);
    for i = 1:length(A)
        psi_inv = -psi(i);
        R_i = [cos(psi_inv)*cos(the(i)) cos(psi_inv)*sin(the(i))*sin(phi(i))-sin(psi_inv)*cos(phi(i)) cos(psi_inv)*sin(the(i))*cos(phi(i))+sin(psi_inv)*sin(phi(i));
               sin(psi_inv)*cos(the(i)) sin(psi_inv)*sin(the(i))*sin(phi(i))+cos(psi_inv)*cos(phi(i)) sin(psi_inv)*sin(the(i))*cos(phi(i))-cos(psi_inv)*sin(phi(i));
               -sin(the(i))             cos(the(i))*sin(phi(i))                                cos(the(i))*cos(phi(i))];
        
        R_i(3,:) = -R_i(3,:);
        R{i,1} = R_i;
    end
    
    while (strcmp(get(hObject,'String'),'Stop'))
        handles = guidata(gcbo);
        j = handles.j;
        guidata(hObject,handles);
        
        pos = [X(j); Y(j); Z(j)];
        Rj = R{j,1};
        
        NrR = Rj*Nr + pos; ErR = Rj*Er + pos; WrR = Rj*Wr + pos; SrR = Rj*Sr + pos;
        mNr = Rj*mN + pos; mEr = Rj*mE + pos; mWr = Rj*mW + pos; mSr = Rj*mS + pos;
        bNSR = Rj*bNS + pos; bEWR = Rj*bEW + pos;
        TopR = Rj*Top + pos; BotR = Rj*Bot + pos;
        NEBR = Rj*NEB + pos; NWBR = Rj*NWB + pos;
        SWBR = Rj*SWB + pos; SEBR = Rj*SEB + pos;
        
        Vij  = Rj*Vb(:,j);
        omij = Rj*omb(:,j);
        
        set(handles.hArmNS,'XData',bNSR(1,:),'YData',bNSR(2,:),'ZData',bNSR(3,:));
        set(handles.hArmEW,'XData',bEWR(1,:),'YData',bEWR(2,:),'ZData',bEWR(3,:));
        set(handles.hMotN ,'XData',mNr(1,:) ,'YData',mNr(2,:) ,'ZData',mNr(3,:));
        set(handles.hMotE ,'XData',mEr(1,:) ,'YData',mEr(2,:) ,'ZData',mEr(3,:));
        set(handles.hMotW ,'XData',mWr(1,:) ,'YData',mWr(2,:) ,'ZData',mWr(3,:));
        set(handles.hMotS ,'XData',mSr(1,:) ,'YData',mSr(2,:) ,'ZData',mSr(3,:));
        set(handles.hRotN ,'XData',NrR(1,:) ,'YData',NrR(2,:) ,'ZData',NrR(3,:));
        set(handles.hRotE ,'XData',ErR(1,:) ,'YData',ErR(2,:) ,'ZData',ErR(3,:));
        set(handles.hRotW ,'XData',WrR(1,:) ,'YData',WrR(2,:) ,'ZData',WrR(3,:));
        set(handles.hRotS ,'XData',SrR(1,:) ,'YData',SrR(2,:) ,'ZData',SrR(3,:));
        set(handles.hTop  ,'XData',TopR(1,:),'YData',TopR(2,:),'ZData',TopR(3,:));
        set(handles.hBot  ,'XData',BotR(1,:),'YData',BotR(2,:),'ZData',BotR(3,:));
        set(handles.hNE   ,'XData',NEBR(1,:),'YData',NEBR(2,:),'ZData',NEBR(3,:));
        set(handles.hNW   ,'XData',NWBR(1,:),'YData',NWBR(2,:),'ZData',NWBR(3,:));
        set(handles.hSW   ,'XData',SWBR(1,:),'YData',SWBR(2,:),'ZData',SWBR(3,:));
        set(handles.hSE   ,'XData',SEBR(1,:),'YData',SEBR(2,:),'ZData',SEBR(3,:));
        set(handles.hOmega,'XData',pos(1),'YData',pos(2),'ZData',pos(3),...
                            'UData',omij(1),'VData',omij(2),'WData',omij(3));
        set(handles.hVel  ,'XData',pos(1),'YData',pos(2),'ZData',pos(3),...
                            'UData',Vij(1),'VData',Vij(2),'WData',Vij(3));
        
        if (j==1)
            set(handles.hTrail,'XData',X(1),'YData',Y(1),'ZData',Z(1));
        elseif (handles.skipFlag==1)
            set(handles.hTrail,'XData',X(1:frameSkipVal:j),...
                                'YData',Y(1:frameSkipVal:j),...
                                'ZData',Z(1:frameSkipVal:j));
            set(handles.hGround,'XData',[xLimits(1) xLimits(2) xLimits(2) xLimits(1)],...
                                 'YData',[yLimits(1) yLimits(1) yLimits(2) yLimits(2)],...
                                 'ZData',[0 0 0 0]);
            handles.skipFlag = 0;
            guidata(hObject,handles)
        else
            set(handles.hTrail,'XData',[get(handles.hTrail,'XData') X(j)],...
                                'YData',[get(handles.hTrail,'YData') Y(j)],...
                                'ZData',[get(handles.hTrail,'ZData') Z(j)]);
        end
        
        handles.AZval = get(handles.AZslider,'Value')*360;
        handles.ELval = get(handles.ELslider,'Value')*90;
        view(handles.axes1,handles.AZval,handles.ELval)
        drawnow
        
        if isfield(handles, 'simTime') && isgraphics(handles.simTime)
            set(handles.simTime,'String',sprintf('%.2f s', tout(j)));
        end
        
        if (j == size(A,1))
            handles.j = 1;
            set(hObject,'String','Start');
            guidata(hObject,handles);
            return
        else
            if (j+frameSkipVal < size(A,1))
                j = j+frameSkipVal;
            else
                j = size(A,1);
            end
        end
        handles = guidata(gcbo);
        if (handles.skipFlag == 1)
            guidata(hObject,handles)
            return
        else
            handles.j = j;
            guidata(hObject,handles);
        end
    end
else
    if strcmp(get(hObject,'String'),'Stop')
        set(hObject,'String','Start');
    end
end

function simTime_CreateFcn(hObject, eventdata, handles)
function axes2_CreateFcn(hObject, eventdata, handles)

% NÓI KHÔNG VỚI LỖI MẤT LAYOUT KHI BẤM NÚT ĐỔI GÓC NHÌN
function XYview_Callback(hObject, eventdata, handles)
set(handles.ELslider,'Value',1);
set(handles.AZslider,'Value',0);
view(handles.axes1,0,90);
drawnow
guidata(hObject,handles);

function XZview_Callback(hObject, eventdata, handles)
set(handles.ELslider,'Value',0);
set(handles.AZslider,'Value',0);
view(handles.axes1,0,0);
drawnow
guidata(hObject,handles);

function YZview_Callback(hObject, eventdata, handles)
set(handles.ELslider,'Value',0);
set(handles.AZslider,'Value',90/360);
view(handles.axes1,90,0);
drawnow
guidata(hObject,handles);

function defaultView_Callback(hObject, eventdata, handles)
set(handles.ELslider,'Value',25/90);
set(handles.AZslider,'Value',35/360)
view(handles.axes1,35,25);
drawnow
guidata(hObject,handles);

function timeSkipButton_Callback(hObject, eventdata, handles)
set(handles.startStop,'String','Start');
tout = evalin('base', 'tout');
TimeSkip = str2double(get(handles.timeSkipEditBox,'String'));
handles.j = find(tout<=TimeSkip, 1,'last');
handles.skipFlag = 1;
guidata(hObject,handles);

function timeSkipEditBox_Callback(hObject, eventdata, handles)
handles.TimeSkip = str2double(get(hObject,'String'));
handles.skipFlag = 0;
guidata(hObject,handles);

function timeSkipEditBox_CreateFcn(hObject, eventdata, handles)
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end
handles.TimeSkip = 0;
guidata(hObject,handles);

function figure1_CreateFcn(hObject, eventdata, handles)
%% add path
addpath('D:\GanJiacheng\files\PKU\大三下\成像原理\MRI\fmri\spm12');

%% file split (erase dummy)
clear; clc;

%1. 输入和输出路径
% 修改为原始156帧BOLD文件的完整路径
inputFile = 'D:\GanJiacheng\files\PhD\fMRI exp\data\BOLD_T1_ep2d_bold_3mm_task_20261208133437_27.nii';
% 输出文件
outputFile = fullfile(fileparts(inputFile), 'BOLD_trim150.nii');
% 参数
TR = 2;
firstKeep = 7;
lastKeep = 156;
expectedVolumes = 156;

%2. 检查原始数据
assert(exist(inputFile,'file')==2, '找不到原始BOLD文件！');
V = spm_vol(inputFile);
fprintf('原始Volume数量：%d\n',numel(V));
assert(numel(V)==expectedVolumes, '原始数据不是156帧，请检查！');
assert(V(1).dim(3)==33, 'Slice数量不是33，请检查！');

%3. 创建临时文件夹
parentDir = fileparts(inputFile);
if isempty(parentDir)
    parentDir = pwd;
end
tmpDir = tempname(parentDir);
mkdir(tmpDir);

%4. 将156帧拆分为独立3D文件
Vsplit = spm_file_split(V,tmpDir);
assert(numel(Vsplit)==156, '拆分数量错误！');

%5. 只保留第7至156帧
Vkeep = Vsplit(firstKeep:lastKeep);
assert(numel(Vkeep)==150, '保留的Volume数量错误！');

%6. 合并为一个4D NIfTI
assert(~exist(outputFile,'file'), '输出文件已经存在，请更改输出文件名！');
spm_file_merge(Vkeep,outputFile,0,TR);

%7. 检查输出
Vcheck = spm_vol(outputFile);
fprintf('\n========== 完成 ==========\n');
fprintf('输出文件：%s\n',outputFile);
fprintf('Volume数量：%d\n',numel(Vcheck));
fprintf('空间维度：%d × %d × %d\n', Vcheck(1).dim);
fprintf('TR：%.2f s\n',TR);
assert(numel(Vcheck)==150, '最终文件不是150帧！');

%8. 清理临时文件
clear V Vsplit Vkeep Vcheck;
[success,msg] = rmdir(tmpDir,'s');
if success
    fprintf('\n临时文件已清理。\n');
else
    warning('临时文件夹未能删除：%s',msg);
end
fprintf('\nBOLD预处理数据准备完成！\n');

%% slice timing check
original = 'D:\GanJiacheng\files\PhD\fMRI exp\data\BOLD_trim150.nii';
stc = 'D:\GanJiacheng\files\PhD\fMRI exp\data\aBOLD_trim150.nii';

V1 = spm_vol(original);
V2 = spm_vol(stc);

fprintf('原始BOLD volume数量：%d\n', numel(V1));
fprintf('空间维度：%d × %d × %d\n',V1(1).dim);
fprintf('Slice Timing输出volume数量：%d\n', numel(V2));
fprintf('空间维度：%d × %d × %d\n',V2(1).dim);

%% realignment plot
rp = load('D:\GanJiacheng\files\PhD\fMRI exp\data\rp_aBOLD_trim150.txt');

figure;

subplot(2,1,1);
plot(rp(:,1:3));
ylabel('Translation (mm)');
legend('X','Y','Z');
title('Head Motion: Translation');

subplot(2,1,2);
plot(rp(:,4:6)*180/pi);
ylabel('Rotation (degree)');
xlabel('Volume');
legend('Pitch','Roll','Yaw');
title('Head Motion: Rotation');

%% normalization check
V = spm_vol('D:\GanJiacheng\files\PhD\fMRI exp\data\wraBOLD_trim150.nii');

fprintf('标准化后 volume 数量：%d\n',numel(V));
fprintf('标准化后空间维度：%d × %d × %d\n',V(1).dim);

%% smooth check
V = spm_vol('D:\GanJiacheng\files\PhD\fMRI exp\data\s4wraBOLD_trim150.nii');

fprintf('Volume数量：%d\n',numel(V));
fprintf('空间维度：%d × %d × %d\n',V(1).dim);

%% prep check
V = spm_vol('D:\GanJiacheng\files\PhD\fMRI exp\data\s4wraBOLD_trim150.nii');
rp = load('D:\GanJiacheng\files\PhD\fMRI exp\data\rp_aBOLD_trim150.txt');

fprintf('BOLD volumes: %d\n',numel(V));
fprintf('BOLD dimensions: %d × %d × %d\n',V(1).dim);
fprintf('Motion parameters: %d × %d\n',size(rp,1),size(rp,2));

assert(numel(V)==150,'BOLD volume数量错误');
assert(size(rp,1)==150,'头动参数行数错误');
assert(size(rp,2)==6,'头动参数列数错误');

%% GLM check
load('SPM.mat', 'SPM');

disp('===== Design matrix columns =====');
for j = 1:numel(SPM.xX.name)
    fprintf('%d: %s\n', j, SPM.xX.name{j});
end

disp('===== Contrast weights =====');
for k = 1:numel(SPM.xCon)
    fprintf('\n%s\n', SPM.xCon(k).name);
    disp(full(SPM.xCon(k).c(:)'));
end

%% ROI plot
clear;
clc;

%1. Load BOLD data
boldFile = 'D:\GanJiacheng\files\PhD\fMRI exp\data\wraBOLD_trim150.nii';
assert(exist(boldFile, 'file') == 2, 'Cannot find wraBOLD.nii. Check the file path.');

V = spm_vol(boldFile);
nVol = numel(V);
TR = 2;

assert(nVol == 150, 'Expected 150 volumes, but found %d.', nVol);

dim = V(1).dim;
fprintf('Number of volumes: %d\n', nVol);
fprintf('Image dimensions: %d x %d x %d\n', dim);

%2. Define bilateral spherical ROIs in MNI space
roiNames = {'Right_V1', 'Left_V1'};

% MNI coordinates: x, y, z
roiCenters = [
     12, -90,   0;    % Right visual cortex
    -12, -90,   0     % Left visual cortex
];

radius = 6;   % mm

%3. Convert voxel coordinates to MNI coordinates
[x, y, z] = ndgrid(1:dim(1), 1:dim(2), 1:dim(3));

XYZmm = V(1).mat * [
    x(:)';
    y(:)';
    z(:)';
    ones(1, numel(x))
];

%4. Create ROI masks
roiMasks = cell(1, 2);
for r = 1:2
    center = roiCenters(r, :)';

    distance2 = sum((XYZmm(1:3, :) - center).^2, 1);
    roiMasks{r} = reshape(distance2 <= radius^2, dim);
    nVox = nnz(roiMasks{r});

    fprintf('%s: %d voxels\n', roiNames{r}, nVox);
    
    assert(nVox >= 10, '%s contains too few voxels. Check ROI coordinates.', roiNames{r});
end

%5. Extract mean signal from each ROI
ROImean = nan(nVol, 2);
for t = 1:nVol
    Y = spm_read_vols(V(t));
    for r = 1:2
        values = Y(roiMasks{r});

        % Exclude invalid values
        values = values(isfinite(values) & values ~= 0);
        assert(~isempty(values), ...
            'No valid voxels in %s, volume %d.', roiNames{r}, t);
        ROImean(t, r) = mean(values);
    end
end

%6. Convert to percent signal change (PSC)
meanSignal = mean(ROImean, 1);
PSC = 100 * (ROImean ./ meanSignal - 1);

%7. Generate time axis
time = (0:nVol-1)' * TR;
totalTime = nVol * TR;   % 300 s

%8. Plot Block Design (top) + ROI time courses (bottom)
figure('Color', 'w', 'Position', [100 100 1050 680]);

% ===== 手动布局：上轨矮、下轨高 =====
left_margin = 0.09;
width       = 0.86;
bottom      = 0.08;
gap         = 0.06;
h_stim      = 0.15;   % 顶部刺激轨高度（压低）
h_data      = 0.64;   % 底部数据轨高度（加高）

pos_y_data = bottom;
pos_y_stim = pos_y_data + h_data + gap;

% ===== 第1轨：Block Design（灰度、直角、左右视野分开） =====
ax1 = subplot('Position', [left_margin pos_y_stim width h_stim]);
hold on;

nCycles  = 5;
blockDur = 30;  % 每个 block 30 s

% 灰度配色：深灰 = 左视野；浅灰 = 右视野
colLeft  = [0.35 0.35 0.35];
colRight = [0.72 0.72 0.72];

% 双通道纵坐标位置（上：Left VF；下：Right VF；最下方留给 Cycle 标签）
yLeft  = [0.66 0.88];
yRight = [0.34 0.56];

for cyc = 1:nCycles
    tLeft  = (cyc-1)*2*blockDur;
    tRight = tLeft + blockDur;

    % Left VF 30 s（深灰直角矩形，白字）
    rectangle('Position', [tLeft+0.3, yLeft(1), blockDur-0.6, yLeft(2)-yLeft(1)], ...
        'FaceColor', colLeft, 'EdgeColor', [0.2 0.2 0.2], 'LineWidth', 0.8);
    text(tLeft+blockDur/2, mean(yLeft), 'L 30s', ...
        'Color', 'w', 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle', 'FontWeight', 'bold', 'FontSize', 7.5);

    % Right VF 30 s（浅灰直角矩形，黑字）
    rectangle('Position', [tRight+0.3, yRight(1), blockDur-0.6, yRight(2)-yRight(1)], ...
        'FaceColor', colRight, 'EdgeColor', [0.2 0.2 0.2], 'LineWidth', 0.8);
    text(tRight+blockDur/2, mean(yRight), 'R 30s', ...
        'Color', 'k', 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle', 'FontWeight', 'bold', 'FontSize', 7.5);

    % Cycle 标注放到 block 下方
    text((cyc-1)*2*blockDur + blockDur, 0.12, sprintf('Cycle %d', cyc), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
        'FontSize', 7.5, 'Color', [0.25 0.25 0.25]);
end

% Cycle 分隔虚线
for c = 1:nCycles-1
    tSep = c * 2 * blockDur;
    plot([tSep tSep], [0.04 0.94], ':', ...
        'Color', [0.65 0.65 0.65], 'LineWidth', 0.8, ...
        'HandleVisibility', 'off');
end

% 兼容旧版 MATLAB 设置坐标轴
set(ax1, 'XLim', [0 totalTime], 'YLim', [0 1], ...
    'XTick', 0:30:totalTime, 'XTickLabel', {}, ...
    'YTick', [mean(yRight) mean(yLeft)], ...
    'YTickLabel', {'Right VF', 'Left VF'}, ...
    'TickLength', [0.003 0.003], 'FontSize', 8.5);
box on;

title('Visual Stimulation Block Design (Left / Right Visual Field, 5 Cycles)', ...
    'FontSize', 10, 'FontWeight', 'bold');
hold off;

% ===== 第2轨：Bilateral Visual Cortex BOLD Time Series =====
ax2 = subplot('Position', [left_margin pos_y_data width h_data]);

h1 = plot(time, PSC(:,1), 'LineWidth', 1.5, 'Color', [0.0000 0.4470 0.7410]);
hold on;
h2 = plot(time, PSC(:,2), 'LineWidth', 1.5, 'Color', [0.8500 0.3250 0.0980]);

% 每 30 s 画淡灰虚线（兼容旧版 MATLAB）
yl = ylim;
for t = 30:30:(totalTime-30)
    if mod(t, 60) == 0
        lc = [0.55 0.55 0.55];   % 60 s（Cycle 边界）
        lw = 0.9;
    else
        lc = [0.78 0.78 0.78];   % 30 s（block 边界）
        lw = 0.6;
    end
    plot([t t], yl, '--', 'Color', lc, 'LineWidth', lw, ...
        'HandleVisibility', 'off');
end
ylim(yl);

% 灰度图例块
hLegL = patch(NaN, NaN, colLeft,  'EdgeColor', [0.2 0.2 0.2]);
hLegR = patch(NaN, NaN, colRight, 'EdgeColor', [0.2 0.2 0.2]);

xlabel('Time (s)');
ylabel('Percent Signal Change (%)');
title('Bilateral Visual Cortex BOLD Time Series', ...
    'FontSize', 10, 'FontWeight', 'bold');

legend([h1 h2 hLegL hLegR], ...
    {'Right V1 BOLD', 'Left V1 BOLD', ...
     'Left VF stim (30 s)', 'Right VF stim (30 s)'}, ...
    'Location', 'best');

% 时间轴刻度：每 30 s 一格
set(ax2, 'XLim', [0 totalTime], ...
    'XTick', 0:30:totalTime, ...
    'XTickLabel', arrayfun(@num2str, 0:30:totalTime, 'UniformOutput', false), ...
    'FontSize', 9);
grid on;
hold off;

% 两轨时间轴联动对齐
linkaxes([ax1 ax2], 'x');

%9. Save results
resultTable = table( ...
    (1:nVol)', ...
    time, ...
    ROImean(:,1), ...
    ROImean(:,2), ...
    PSC(:,1), ...
    PSC(:,2), ...
    'VariableNames', { ...
        'Volume', ...
        'Time_s', ...
        'Right_V1_Mean', ...
        'Left_V1_Mean', ...
        'Right_V1_PSC', ...
        'Left_V1_PSC'});

writetable(resultTable, ...
    'Visual_ROI_TimeSeries.csv');

save('Visual_ROI_TimeSeries.mat', ...
    'ROImean', 'PSC', 'time', ...
    'roiCenters', 'radius', 'roiNames');

fprintf('\nTime series extraction completed!\n');

%10. Average across 5 cycles and plot mean single-cycle response
% 假设前面已存在：PSC, nVol, TR, roiNames, nCycles, blockDur, colLeft, colRight

TR_per_cycle = round(2 * blockDur / TR);   % 60s / 2s = 30 volumes per cycle
assert(nVol == nCycles * TR_per_cycle, ...
    'Total volumes (%d) do not match %d cycles x %d TR/cycle.', ...
    nVol, nCycles, TR_per_cycle);

% 将 PSC [nVol x 2] 重塑为 [TR_per_cycle x nCycles x 2]
PSC_cyc  = reshape(PSC, TR_per_cycle, nCycles, 2);

% 跨 5 个 Cycle 求均值与 SEM
PSC_mean = squeeze(mean(PSC_cyc, 2));                % [30 x 2]
PSC_std  = squeeze(std(PSC_cyc, 0, 2));              % [30 x 2]
PSC_sem  = PSC_std / sqrt(nCycles);                  % [30 x 2]

% 单周期时间轴（0 ~ 58 s，最后一点覆盖到 60 s）
t_cyc = (0:TR_per_cycle-1)' * TR;
cycTotal = 2 * blockDur;   % 60 s

% 单独画一张图
figure('Color', 'w', 'Position', [120 120 820 640]);

% ===== 手动布局：上轨矮、下轨高 =====
left_margin = 0.11;
width       = 0.84;
bottom      = 0.10;
gap         = 0.07;
h_stim      = 0.13;
h_data      = 0.56;

pos_y_data = bottom;
pos_y_stim = pos_y_data + h_data + gap;

% ===== 上轨：平均后的单 Cycle Block Design（灰度、直角） =====
ax1 = subplot('Position', [left_margin pos_y_stim width h_stim]);
hold on;

yLeft  = [0.58 0.90];
yRight = [0.20 0.52];

% Left VF 0–30 s（深灰）
rectangle('Position', [0.3, yLeft(1), blockDur-0.6, yLeft(2)-yLeft(1)], ...
    'FaceColor', colLeft, 'EdgeColor', [0.2 0.2 0.2], 'LineWidth', 0.8);
text(blockDur/2, mean(yLeft), 'Left VF 30 s', ...
    'Color', 'w', 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'middle', 'FontWeight', 'bold', 'FontSize', 8);

% Right VF 30–60 s（浅灰）
rectangle('Position', [blockDur+0.3, yRight(1), blockDur-0.6, yRight(2)-yRight(1)], ...
    'FaceColor', colRight, 'EdgeColor', [0.2 0.2 0.2], 'LineWidth', 0.8);
text(blockDur + blockDur/2, mean(yRight), 'Right VF 30 s', ...
    'Color', 'k', 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'middle', 'FontWeight', 'bold', 'FontSize', 8);

% 30 s 分界虚线
plot([blockDur blockDur], [0.05 0.95], ':', ...
    'Color', [0.5 0.5 0.5], 'LineWidth', 0.9, 'HandleVisibility', 'off');

set(ax1, 'XLim', [0 cycTotal], 'YLim', [0 1], ...
    'XTick', 0:10:cycTotal, 'XTickLabel', {}, ...
    'YTick', [mean(yRight) mean(yLeft)], ...
    'YTickLabel', {'Right VF', 'Left VF'}, ...
    'FontSize', 8.5);
box on;
title('Average Block Design across 5 Cycles (1 Cycle = 60 s)', ...
    'FontSize', 10, 'FontWeight', 'bold');
hold off;

% ===== 下轨：5 Cycle 平均 BOLD 曲线（Mean ± SEM） =====
ax2 = subplot('Position', [left_margin pos_y_data width h_data]);
hold on;

c1 = [0.0000 0.4470 0.7410];   % Right_V1 配色
c2 = [0.8500 0.3250 0.0980];   % Left_V1 配色

% 半透明/浅色 SEM 阴影带（兼容旧版 MATLAB：用浅色实心 fill 绘制）
fill([t_cyc; flipud(t_cyc)], ...
     [PSC_mean(:,1)+PSC_sem(:,1); flipud(PSC_mean(:,1)-PSC_sem(:,1))], ...
     [0.75 0.85 0.95], 'EdgeColor', 'none', 'HandleVisibility', 'off');
fill([t_cyc; flipud(t_cyc)], ...
     [PSC_mean(:,2)+PSC_sem(:,2); flipud(PSC_mean(:,2)-PSC_sem(:,2))], ...
     [0.98 0.82 0.72], 'EdgeColor', 'none', 'HandleVisibility', 'off');

% 均值曲线
h1 = plot(t_cyc, PSC_mean(:,1), 'LineWidth', 1.7, 'Color', c1);
h2 = plot(t_cyc, PSC_mean(:,2), 'LineWidth', 1.7, 'Color', c2);

% 30 s 分界与 0 基线参考线
yl = ylim;
plot([blockDur blockDur], yl, '--', 'Color', [0.45 0.45 0.45], ...
    'LineWidth', 0.9, 'HandleVisibility', 'off');
plot([0 cycTotal], [0 0], ':', 'Color', [0.7 0.7 0.7], ...
    'LineWidth', 0.7, 'HandleVisibility', 'off');
ylim(yl);

xlabel('Time within cycle (s)');
ylabel('Percent Signal Change (%)');
title(sprintf('Cycle-Averaged BOLD Response (Mean ± SEM, n = %d cycles)', nCycles), ...
    'FontSize', 10, 'FontWeight', 'bold');

legend([h1 h2], {roiNames{1}, roiNames{2}}, 'Location', 'best');

set(ax2, 'XLim', [0 cycTotal], ...
    'XTick', 0:10:cycTotal, ...
    'XTickLabel', arrayfun(@num2str, 0:10:cycTotal, 'UniformOutput', false), ...
    'FontSize', 9);
grid on;
hold off;

% 上下两轨时间轴联动
linkaxes([ax1 ax2], 'x');

% 可选：把平均后的单周期结果也保存下来
PSC_cycle_avg_table = table( ...
    t_cyc, ...
    PSC_mean(:,1), PSC_sem(:,1), ...
    PSC_mean(:,2), PSC_sem(:,2), ...
    'VariableNames', { ...
        'Time_within_cycle_s', ...
        'Right_V1_Mean_PSC', 'Right_V1_SEM_PSC', ...
        'Left_V1_Mean_PSC',  'Left_V1_SEM_PSC'});

writetable(PSC_cycle_avg_table, 'Visual_ROI_CycleAveraged_TimeSeries.csv');

%% GLM plot
% ============================================================
% Step 1: SPM VOI extraction (bilateral visual cortex)
% Step 2: Compare raw and GLM-adjusted ROI time series
% ============================================================
clear;
clc;

%1. Paths and parameters

spmMatFile  = 'D:\GanJiacheng\files\PhD\fMRI exp\analysis\SPM.mat';
rawCsvFile  = 'D:\GanJiacheng\files\PhD\fMRI exp\analysis\Visual_ROI_TimeSeries.csv';

assert(exist(spmMatFile, 'file') == 2, 'Cannot find SPM.mat.');
assert(exist(rawCsvFile, 'file') == 2, 'Cannot find Visual_ROI_TimeSeries.csv.');

spmDir = fileparts(spmMatFile);

% ROI definitions (must match preprocessing extraction)
roiNames   = {'Right_V1', 'Left_V1'};
roiCenters = [
     12, -90, 0;    % Right V1
    -12, -90, 0     % Left V1
];
radius = 6;   % mm

%2. Load SPM.mat and find Effects of Interest F-contrast
load(spmMatFile, 'SPM');

iEOI = [];
for k = 1:numel(SPM.xCon)
    if strcmp(SPM.xCon(k).name, 'effect of interest') && strcmpi(SPM.xCon(k).STAT, 'F')
        iEOI = k;
        break;
    end
end

assert(~isempty(iEOI), 'Effects of Interest F-contrast not found.');
fprintf('Using F-contrast index: %d\n', iEOI);

%3. Run SPM VOI extraction

% Remove old VOI files to avoid ambiguity
for r = 1:numel(roiNames)
    oldFiles = dir(fullfile(spmDir, sprintf('VOI_%s_*.mat', roiNames{r})));
    for f = 1:numel(oldFiles)
        delete(fullfile(spmDir, oldFiles(f).name));
    end
end

spm('defaults', 'fmri');
spm_jobman('initcfg');

matlabbatch = {};

for r = 1:numel(roiNames)
    matlabbatch{r}.spm.util.voi.spmmat = {spmMatFile};
    matlabbatch{r}.spm.util.voi.adjust = iEOI;
    matlabbatch{r}.spm.util.voi.session = 1;
    matlabbatch{r}.spm.util.voi.name = roiNames{r};

    matlabbatch{r}.spm.util.voi.roi{1}.sphere.centre = roiCenters(r, :);
    matlabbatch{r}.spm.util.voi.roi{1}.sphere.radius = radius;
    matlabbatch{r}.spm.util.voi.roi{1}.sphere.move.fixed = 1;

    matlabbatch{r}.spm.util.voi.expression = 'i1';
end

spm_jobman('run', matlabbatch);
fprintf('\nVOI extraction completed!\n');

%4. Load raw mean PSC

Raw = readtable(rawCsvFile);

time = Raw.Time_s;
rawRight = Raw.Right_V1_PSC;
rawLeft  = Raw.Left_V1_PSC;

nVol = numel(time);

%5. Load newly generated SPM VOI results

R = load(fullfile(spmDir, 'VOI_Right_V1_1.mat'));
L = load(fullfile(spmDir, 'VOI_Left_V1_1.mat'));

% Adjusted voxel-wise data
YR = R.xY.y;
YL = L.xY.y;

% Ensure rows correspond to volumes
if size(YR, 1) ~= nVol && size(YR, 2) == nVol
    YR = YR';
end
if size(YL, 1) ~= nVol && size(YL, 2) == nVol
    YL = YL';
end

assert(size(YR, 1) == nVol && size(YL, 1) == nVol, ...
    'VOI time series do not match the 150 BOLD volumes.');

fprintf('Right V1 voxels: %d\n', size(YR, 2));
fprintf('Left V1 voxels: %d\n', size(YL, 2));

%6. Average adjusted signal across ROI voxels

adjRight = mean(YR, 2);
adjLeft  = mean(YL, 2);

% Standardize for plotting
adjRightZ = (adjRight - mean(adjRight)) / std(adjRight);
adjLeftZ  = (adjLeft - mean(adjLeft)) / std(adjLeft);

%7. Plot raw ROI mean PSC

figure('Color', 'w');
plot(time, rawRight, 'LineWidth', 1.5);
hold on;
plot(time, rawLeft, 'LineWidth', 1.5);

% Compatible vertical dashed lines (replace xline)
yl = ylim;
for t = 30:30:270
    plot([t t], yl, '--', 'Color', [0.6 0.6 0.6], ...
        'LineWidth', 0.8, 'HandleVisibility', 'off');
end
ylim(yl);

xlabel('Time (s)');
ylabel('Percent Signal Change (%)');
title('Raw ROI Mean BOLD Signal');
legend('Right V1', 'Left V1', 'Location', 'best');
xlim([0 298]);
grid on;

%8. Plot GLM-adjusted ROI mean

figure('Color', 'w');
plot(time, adjRightZ, 'LineWidth', 1.5);
hold on;
plot(time, adjLeftZ, 'LineWidth', 1.5);

yl = ylim;
for t = 30:30:270
    plot([t t], yl, '--', 'Color', [0.6 0.6 0.6], ...
        'LineWidth', 0.8, 'HandleVisibility', 'off');
end
ylim(yl);

xlabel('Time (s)');
ylabel('Standardized signal (Z)');
title('GLM-adjusted ROI Mean BOLD Signal');
legend('Right V1', 'Left V1', 'Location', 'best');
xlim([0 298]);
grid on;

%9. Save combined results

Result = table( ...
    time, ...
    rawRight, rawLeft, ...
    adjRight, adjLeft, ...
    adjRightZ, adjLeftZ, ...
    'VariableNames', { ...
        'Time_s', ...
        'Raw_Right_V1_PSC', ...
        'Raw_Left_V1_PSC', ...
        'Adjusted_Right_V1', ...
        'Adjusted_Left_V1', ...
        'Adjusted_Right_V1_Z', ...
        'Adjusted_Left_V1_Z'});

writetable(Result, 'Visual_ROI_Raw_and_Adjusted.csv');

save('Visual_ROI_Raw_and_Adjusted.mat', ...
    'Result', 'YR', 'YL', ...
    'adjRight', 'adjLeft', ...
    'adjRightZ', 'adjLeftZ', ...
    'roiNames', 'roiCenters', 'radius');

fprintf('\nAll time series saved!\n');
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

aved!\n');
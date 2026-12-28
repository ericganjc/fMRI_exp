左右视野视觉刺激任务态 fMRI 实验报告 LaTeX 源文件包

文件：
- report.tex       主报告源文件（XeLaTeX）
- references.bib   参考文献数据库
- figures/         放置实验截图和曲线的文件夹

编译方式：
1. 将 report.tex、references.bib 和 figures/ 放在同一目录。
2. 使用 XeLaTeX + Biber 编译：
   xelatex report.tex
   biber report
   xelatex report.tex
   xelatex report.tex
   或使用 latexmk -xelatex -use-biber report.tex

图片：
报告已为图片预留占位框。请将图片复制到 figures/，并使用 report.tex 中相应的文件名替换：
01_acquisition.png
02_task_timeline.png
03_dicom_conversion.png
04_dummy_removal.png
05_slice_timing.png
06_realign_parameters.png
07_motion_parameters.png
08_coregistration.png
09_segmentation.png
10_normalisation.png
11_smoothing.png
12_design_matrix.png
13_contrast_setup.png
14_preprocessing_qc.png
15_both_fwe.png
16_left_baseline_fwe.png
17_right_baseline_fwe.png
18_left_right_fwe.png
19_right_left_fwe.png
20_both_unc_cluster.png
21_activation_overlay.png
22_roi_definition.png
23_roi_timecourse.png

若图片文件不存在，LaTeX 会保留带文件名和建议内容的占位框，报告仍可编译。

提交前请核对：
- Slice Timing 实际输入 TA=1.92 s 与 33 slices、TR=2 s 的扫描时间信息；若均匀切片间隔，SPM 常用估算为 2 - 2/33 = 1.939 s，但应以 DICOM/JSON 的实际时间为准。
- DICOM 转换工具及版本、SPM/MATLAB 版本、必要的扫描参数（例如 FOV、相位编码方向）。
- 结构像/功能像配准截图及 MNI overlay 图像。
- 作者姓名、学号、院所和贡献说明。
- ROI 时间曲线图的实际趋势描述应以最终保存的曲线为准。

MoS2 激子-极化激元色散关系拟合工具 (README V4.1)

1. 项目简介

本项目是一套基于 MATLAB 的高级分析工具，专门用于拟合二维材料二硫化钼 (MoS2) 微腔结构中的激子-极化激元 (Exciton-Polariton) 的能量色散关系。

V4.1 版重大更新： 程序现在是一个双模式拟合工具，支持两种截然不同的物理情景：

电场调控 (Electric Field) 模式:

物理模型: 描述微腔光子与多个激子模（A1s, B, IE）的耦合。

核心现象: 依赖于外加电压 V，通过斯塔克效应 (Stark Effect) 引起层间激子(IE)的分裂 (IE1, IE2)。

适用场景: 拟合变电压的电场调控实验数据。

载流子掺杂 (Doping) 模式:

物理模型: 描述光子与不同激子种类（如中性激子 A1s-Neutral, 带电激子A1s-Trion, B激子等）的耦合。

核心现象: 模拟激子-三激子转换以及因掺杂导致的激子淬灭（即某些激子模式消失）。此模型不依赖于电压 V 引起的斯塔克分裂。

适用场景: 拟合不同掺杂浓度或因掺杂导致激子态减少的实验数据。

本工具通过两步优化算法（遗传算法+序列二次规划）来精确拟合模型的物理参数，最终实现对复杂极化激元能支的精确描述。

2. 核心功能

双物理模型 (Dual Physical Models):

电场模式: 采用 5x5（V≠0）或 4x4（V=0）的哈密顿量矩阵，精确描述斯塔克分裂。

Doping 模式: 采用一个灵活的 (N+1)x(N+1) “星型耦合”哈密顿量，其中 N 为激子数量。

动态模型选择 (Dynamic Model Selection - Doping 模式):

在 Doping 模式下，程序会首先显示实验数据图供用户参考。

用户可以根据观察到的能支数量，手动选择使用 1, 2, 3, 或 4 激子模型进行拟合，极大地提高了拟合的物理准确性和灵活性。

强大的两步优化策略 (Powerful Two-Step Optimization):

首先使用遗传算法 (Genetic Algorithm, GA) 进行全局参数搜索，避免陷入局部最优解。

随后利用 fmincon 函数 (基于序列二次规划 SQP 算法) 对 GA 的结果进行局部精修，获得高精度参数。

智能交互式能支标记 (Intelligent Branch Labeling):

工具会根据用户所选的模式 (电场或Doping) 及其子选项 (如激子数量) 自动加载对应的初始理论曲线。

用户可直观地将实验能支精确匹配到对应的理论能支上，并可选择性地忽略某些不清晰的能支，或者把几个区域合成一个能支拟合。

高度自动化 (High Automation):

自动从文件名中（例如 data_-1.5V_points.mat）解析电压值 V (该值在电场模式中用于计算，在Doping模式中仅用于显示)。

自动根据所选模式调用对应的配置文件、哈密顿量、目标函数和绘图脚本。

全面的结果可视化 (Comprehensive Visualization):

拟合完成后，程序会调用特定模式的绘图脚本 (<code>plot_results_new_model.m</code> 或 <code>plot_results_doping_model.m</code>) 来生成包含所有信息的图表，并根据模式保存结果 (例如 ..._field_final_fit.png 或 ..._doping_3X_final_fit.png)。

3. 工作流程

  0.  调整参数

          get_config件中调整参数的初始值和上下界

数据准备:

准备一个 ..._extracted_points.mat 文件。

文件应包含 processedData (原始数据) 和 final_branches (提取的数据点) 两个变量。

运行主脚本:

在 MATLAB 中运行 main_mos2.m。

加载数据:

在弹出的窗口中选择您准备好的 ..._extracted_points.mat 文件。

[V4 新增] 模式选择:

程序会弹出第一个对话框，请选择您要拟合的物理模型：

Electric Field (电场调控)

Doping (载流子掺杂)

分支流程 (Branching Workflow):

如果选择 'Electric Field':

程序将进入电场模式的【交互式能支标记】窗口 (步骤 6)。

如果选择 'Doping':

a. 参考数据: 程序会首先弹出一个 [实验数据参考] 图窗，仅显示您的实验数据点。

b. 选择激子数: 随后，程序会弹出第二个对话框，请您参考刚刚的图像，输入要拟合的激子数量 (1, 2, 3, 或 4)。

c. 加载配置: 程序会根据您的选择（例如 3）自动加载 get_config_doping_3X.m 配置文件。

d. 程序将进入Doping模式的【交互式能支标记】窗口 (步骤 6)。

交互式能支标记:

程序会弹出标记窗口 (电场模式或Doping模式)。

请根据 MATLAB 命令行的提示，为每一条实验分支（例如 "实验分支 1"）输入它所对应的理论模式的编号。

如果您想忽略某条实验分支，请输入 0。

自动优化:

标记完成后，程序将自动开始执行 GA 和 fmincon 优化。

查看并保存结果:

优化完成后，程序会弹出最终的拟合结果图 (电场模式或Doping模式)。

在您的数据文件目录下，会生成两个新的文件，文件名会根据模式和激子数量自动生成，例如：

..._field_final_fit_results.mat

..._field_final_fit_figure.png

或者

..._doping_3X_final_fit_results.mat (如果选择了3激子Doping)

..._doping_3X_final_fit_figure.png

4. 文件结构说明

A. 主控与通用文件 (Main Control & Common Files)

main_mos2.m

(V4.1 版主控脚本)。您唯一需要运行的文件。负责模式选择 (Electric Field / Doping)、Doping 激子数量选择、以及调用相应模式的函数集。

unpack_params_new_model.m

(通用参数解包)。一个由 config 动态驱动的辅助函数。它将优化器的一维参数向量 P 解包成一个结构体。两个模式共用此文件。

extract_voltage_from_filename.m

(通用电压提取)。从文件名中提取电压 V 的辅助函数。

B. "Electric Field" 模式专属文件

get_config_new_model.m

电场模式配置。定义电场模式下的自由/固定参数、边界和初始值。

hamiltonian_mos2_model.m

电场模式哈密顿量。定义了包含斯塔克分裂 (依赖 V) 的 5x5/4x4 矩阵。

interactive_label_branches.m

电场模式标记工具。调用 hamiltonian_mos2_model 来生成理论曲线。

objective_function_new_model.m

电场模式目标函数。调用 hamiltonian_mos2_model 来计算误差。

plot_results_new_model.m

电场模式绘图脚本。负责绘制电场模式的裸模（包含 IE1, IE2）。

C. "Doping" 模式专属文件

get_config_doping_1X.m

get_config_doping_2X.m

get_config_doping_3X.m

get_config_doping_4X.m

Doping 模式配置。分别为 1, 2, 3, 4 激子模型定义了参数。

hamiltonian_doping_model.m

Doping 模式动态哈密顿量。一个灵活的函数，它会读取 config 中的激子数量 N，并自动构建一个 (N+1)x(N+1) 的星型耦合矩阵。

interactive_label_branches_doping.m

Doping 模式标记工具。调用 hamiltonian_doping_model 来生成理论曲线。

objective_function_doping_model.m

Doping 模式目标函数。调用 hamiltonian_doping_model 来计算误差。

plot_results_doping_model.m

Doping 模式动态绘图脚本。一个灵活的脚本，它会读取 config 并自动绘制出 1-4 激子的裸模曲线。

5. 运行环境

MATLAB (建议 R2018a 或更高版本)

Optimization Toolbox™ (用于 fmincon)

Global Optimization Toolbox™ (用于 ga)
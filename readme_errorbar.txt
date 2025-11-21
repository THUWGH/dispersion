README: 激子-极化激元拟合 Error Bar 独立计算工具 (V1.0)

========================================================================
注意: 本工具是一个独立的【诊断与计算】脚本。
它不执行拟合，而是用于对一个【已经完成】的拟合结果 (.mat 文件)
进行 Error Bar (置信区间) 的计算。

V1.0 (2025-11-11)
========================================================================

1. 项目简介

本项目是 V4.6 版拟合工具套件的一个独立组件。

在 V4.5 中，Error Bar 计算被集成在主拟合脚本 (main_mos2) 中，但这导致了难以诊断的 NaN (Not a Number) 错误。

本项目根据您的要求，将 Error Bar 计算流程与拟合过程完全分离。它允许您加载一个已有的拟合结果，并独立、透明地为其计算参数不确定度，同时在命令行中提供详细的诊断信息，以帮助定位任何潜在问题 (例如 NaN 的来源)。

2. 核心功能与 NaN 诊断

本工具 (calculate_error_bars_standalone.m) 的核心是解决 Error Bar 计算中的 NaN 问题。

* **分离式工作流 (Separated Workflow):**
    程序会要求您分别选择两个文件：
    1.  `..._final_fit_results.mat` (包含拟合参数 P_final 和 config)。
    2.  `..._extracted_points.mat` (包含原始数据点 final_branches)。

* **关键依赖项检查 (V4.6 修复):**
    此工具 *必须* 加载由 `main_mos2_v_errorbar.m (V4.6)` 或更高版本生成的结果文件。
    因为 V4.6 版的主脚本已被修改，会额外保存一个计算 Error Bar 所必需的变量：
    `fit_results.branch_mapping` (能支映射关系)。
    如果缺少此字段 (V4.5 及更早版本)，本工具会立即报错并终止。

* **全面的 NaN 诊断流程:**
    本工具在计算的每一步都会向 MATLAB 命令行输出诊断信息，帮助您定位问题：
    1.  **[诊断 1] 残差向量 (Residuals):** 检查 `calculate_residuals_vector` 的输出。
        - 报告数据点总数 (N_points)。
        - 报告残差向量中 NaN 或 Inf 的数量。
    2.  **[诊断 2] 雅可比矩阵 (Jacobian):** 检查 `calculate_jacobian_numerical` 的输出。
        - 报告 J 矩阵中 NaN 或 Inf 的数量。
    3.  **[诊断 3] 自由参数 (M_free):** 检查 `config.is_param_free` 向量。
        - 报告您手动设置的“自由参数” M_free 的数量。
    4.  **[诊断 4] 自由度 (DoF):** 检查 (N_points - M_free) 的值。
        - 如果 (N <= M)，这是导致 NaN 的一个常见统计原因 (参数过多或数据过少)。
    5.  **[诊断 5] nlparci 输出:** 检查 `nlparci` 本身的输出。
        - 如果在前 4 步都正常后 `nlparci` 仍返回 NaN，通常表示“秩亏”(Rank Deficiency)，即您的某些“自由”参数在模型中是线性相关的。

* **结果保存:**
    计算成功后，脚本会将所有新的 Error Bar 字段 (例如 `std_errors_struct`, `confidence_intervals_struct` 等) 添加到您加载的 `..._final_fit_results.mat` 文件中并**覆盖保存**。

3. 工作流程

您现在的工作流被分为两个独立步骤：

**步骤 A: 执行拟合 (使用 V4.6 主脚本)**

1.  运行 `main_mos2_v_errorbar.m` (V4.6 版)。
2.  (与以前一样) 选择 `..._extracted_points.mat` 数据文件。
3.  (与以前一样) 选择模型 (例如 Doping 3X)。
4.  (与以前一样) 交互式标记能支。
5.  程序运行 GA 和 fmincon 并完成拟合。
6.  程序将 `fit_results` (包含新的 `branch_mapping`) 保存到 `..._final_fit_results.mat` 并退出。
    *(注意: 此脚本不再尝试计算 Error Bar)*

**步骤 B: 独立计算 Error Bar (使用 V1.0 诊断脚本)**

1.  运行 `calculate_error_bars_standalone.m`。
2.  在第一个文件选择窗口中，选择您在【步骤 A】中生成的 `..._final_fit_results.mat` 文件。
3.  在第二个文件选择窗口中，选择【步骤 A】所使用的 `..._extracted_points.mat` 原始数据文件。
4.  脚本将自动执行所有诊断和计算步骤。
5.  **观察 MATLAB 命令行窗口** 中的 [诊断 1/5] 到 [诊断 5/5] 信息，分析计算是否成功，或定位 NaN 的来源。
6.  脚本完成运行，您的 `..._final_fit_results.mat` 文件已被更新，现已包含 Error Bar 信息。

4. 文件结构 (Error Bar 工具 V1.0 套件)

**A. 主程序 (2 个)**

* `main_mos2_v_errorbar.m` (V4.6): **[已修改]** 这是您**必须使用**的新版拟合主脚本。它唯一的改动是在保存结果时额外保存了 `fit_results.branch_mapping`。
* `calculate_error_bars_standalone.m`: **[新]** 这是您运行的独立 Error Bar 计算与诊断脚本。

**B. 辅助函数 (3 个 - 均为新文件)**

* `calculate_residuals_vector.m`: **[新]** 辅助函数 (1/3)。根据 `branch_mapping` 计算 N x 1 的有符号残差向量。
* `calculate_jacobian_numerical.m`: **[新]** 辅助函数 (2/3)。根据 `config.is_param_free` 高效计算 N x M 的雅可比矩阵。
* `process_ci_results.m`: **[新]** 辅助函数 (3/3)。将 `nlparci` 的矩阵输出格式化为易读的 `struct`。

**C. 配置文件 (已修改)**

* `get_config_doping_3X_v_errorbar.m` (示例): **[已修改]** 配置文件现在必须包含 `param_names_in_order` (字符串列表) 和 `is_param_free` (逻辑向量)，用于手动控制 Error Bar 计算。

5. 运行环境

* MATLAB (建议 R2018a 或更高版本)
* Optimization Toolbox™ (用于 fmincon)
* Global Optimization Toolbox™ (用于 ga)
* **Statistics and Machine Learning Toolbox™ (用于 `nlparci` 函数，Error Bar 计算的必需项)**


Error Bar 独立计算工具 - 调试摘要 (V1.4)

本文档总结了从 V1.0（N_points: 0 错误）到 V1.4（解决巨大误差值）的调试过程。

1. 当前状态 (V1.3 -> V1.4)

问题： 脚本可以运行，但在 [诊断 5/5] 之后报告了天文数字般的标准误差 (e.g., 3.72e+05) [cite: user output]。

根本原因：
我们在日志中发现了一个“幽灵”Bug：[诊断 1/5] 报告 N_points: 252 [cite: user output]，而 [诊断 2/5] 中的雅可比矩阵日志（来自 calculate_jacobian_numerical [cite: calculate_jacobian_numerical.m, line 22]）报告 N: 47 [cite: user output]。

这是因为 calculate_residuals_vector (V1.3 版) 中存在一个灾难性的逻辑错误。在 for 循环的末尾，all_residuals = all_residuals(valid_points); 这一行（用于过滤 NaN）被错误地实现，导致它在每次循环时都会截断 all_residuals 向量。

最终，all_residuals 向量只包含了最后一个能支的数据（47 个点），而 N_points 变量却（错误地）累加到了 252。

nlparci [cite: calculate_error_bars_standalone.m, line 141] 收到了一个 47 点的残差向量和一个 47 行的雅可比矩阵，但在主脚本 [cite: calculate_error_bars_standalone.m, line 128] 中使用了错误的 N_points=252 来计算自由度 (DoF)，导致了统计计算崩溃和巨大的误差值。

解决方案 (V1.4)：
calculate_residuals_vector (见下文) 已被修复。N_points 现在在外部由 length(all_residuals) 决定，并且删除了 for 循环内部的错误过滤逻辑。

2. 已解决的问题 (调试历史)

问题 #1: N_points = 0 (数据维度错误)

现象: calculate_error_bars_standalone [cite: calculate_error_bars_standalone.m] 在 [诊断 1/5] 报告 N_points: 0 [cite: original user output]。

原因: V2.0 诊断发现 final_branches [cite: previous user output] 是 Nx3 格式。而 calculate_residuals_vector [cite: calculate_residuals_vector.m, line 29] 硬编码从第 2 列 ((:, 2)) 提取能量。

状态: 已解决 (V1.1)。修复为 exp_E = final_branches{i}(:, 3);。

问题 #2: N_points = 0 (模型接口不匹配)

现象: 修复 #1 后，V2.0 诊断[cite: previous user output]显示 feval(hamiltonian_doping_model, ...) [cite: calculate_residuals_vector.m, line 35] 失败，错误来自 unpack_params_new_model [cite: unpack_params_new_model.m, line 17]。

原因: calculate_residuals_vector (V1.1) 提前解包了 P 向量为 params_struct [cite: calculate_residuals_vector.m, line 8]，然后将 struct 传递给了 hamiltonian_doping_model [cite: hamiltonian_doping_model.m]。但 hamiltonian_doping_model [cite: hamiltonian_doping_model.m, line 2] 期望接收的是原始 P 向量，因为它会自己在第 14 行[cite: hamiltonian_doping_model.m]调用 unpack_params_new_model。

状态: 已解决 (V1.2)。修复了 calculate_residuals_vector，使其传递原始 P 向量，并删除了多余的解包调用 [cite: calculate_residuals_vector.m, line 8, 35]。

问题 #3: Error: ...数组的大小不兼容

现象: 修复 #2 后，脚本在 calculate_residuals_vector (约第 46 行) 崩溃 [cite: previous user output]。

原因: hamiltonian_doping_model [cite: hamiltonian_doping_model.m, line 103] 返回 [dims x k_points] (e.g., 4x67) 的矩阵。而 calculate_residuals_vector (V1.2) [cite: calculate_residuals_vector.m, line 45] 错误地按列 ((:, label)) 提取能支，得到 4x1 向量，这与实验数据 exp_E (67x1) 不匹配。

状态: 已解决 (V1.3)。修复了 calculate_residuals_vector [cite: calculate_residuals_vector.m, line 45]，使其按行提取并转置 ((label, :)')。

3. 最终修复文件

请使用下面的 calculate_residuals_vector.m (V1.4) 文件，它已包含上述所有问题的修复。
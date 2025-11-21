% =========================================================================
%           Error Bar 独立计算脚本 (V1.2 - 相关性矩阵诊断版)
%
%   目的:
%   1. 将 Error Bar 计算与拟合过程分离。
%   2. 加载已有的数据和拟合结果。
%   3. 包含详细的调试信息，以诊断 "NaN" 问题。
%   4. [V1.1] 增加 3-Sigma 截断 (稳健估计) 以移除离群点。
%   5. [V1.2] 增加参数相关性矩阵 (Correlation Matrix) 诊断。
%
%   使用方法:
%   1. 确保您的 `..._final_fit_results.mat` 文件是
%      由 `main_mos2_v_errorbar.m` (V4.6 或更高版本) 生成的
%      (因为它必须包含 `fit_results.branch_mapping`)。
%   2. 运行此脚本。
%   3. 按提示选择“拟合结果文件” (..._final_fit_results.mat)。
%   4. 按提示选择“原始数据文件” (..._extracted_points.mat)。
% =========================================================================

clear; close all; clc;
fprintf('--- 独立 Error Bar 计算与诊断脚本 (V1.2) ---\n\n');

%% --- 步骤 1: 加载用户选择的拟合结果 ---
fprintf('--> 步骤 1: 请选择您要计算 Error Bar 的 `..._final_fit_results.mat` 文件...\n');
[fit_fileName, fit_filePath] = uigetfile('*.mat', '请选择 拟合结果文件');
if isequal(fit_fileName, 0), disp('用户取消，程序已终止。'); return; end
full_fit_path = fullfile(fit_filePath, fit_fileName);
fprintf('正在加载拟合结果: %s\n', full_fit_path);
load(full_fit_path, 'fit_results'); % 加载 fit_results 结构体

%% --- 步骤 2: 加载对应的原始数据点 ---
% (V1.0: 暂时手动选择。未来可以从 fit_results.source_file 自动加载)
fprintf('\n--> 步骤 2: 请选择与上述拟合对应的 `..._extracted_points.mat` 文件...\n');
[points_fileName, points_filePath] = uigetfile('*.mat', '请选择 原始数据文件');
if isequal(points_fileName, 0), disp('用户取消，程序已终止。'); return; end
full_points_path = fullfile(points_filePath, points_fileName);
fprintf('正在加载原始数据: %s\n', full_points_path);
load(full_points_path, 'final_branches'); % 只需要 final_branches

%% --- 步骤 3: 提取所有必要组件 ---
fprintf('\n--> 步骤 3: 正在解包 (unpack) 拟合数据...\n');
try
    P_final = fit_results.P_final_vector;
    config = fit_results.config;
    branch_labels = fit_results.branch_mapping; % <-- *** 关键检查点 1 ***
    
    if isempty(branch_labels)
        error('branch_mapping_is_empty', 'fit_results.branch_mapping 字段为空!');
    end
catch ME
    if strcmp(ME.identifier, 'MATLAB:nonExistentField') || strcmp(ME.identifier, 'branch_mapping_is_empty')
        fprintf('\n--- *** 致命错误 *** ---\n');
        fprintf('您选择的 `..._final_fit_results.mat` 文件不包含 "branch_mapping" 字段。\n');
        fprintf('这意味着它是由旧版 (V4.5 或更早) 的 `main_mos2.m` 生成的。\n');
        fprintf('请使用 `main_mos2_v_errorbar.m` (V4.6) 重新运行一次拟合，\n');
        fprintf('以生成包含 "branch_mapping" 的新 .mat 文件，然后再试。\n');
        fprintf('程序已终止。\n');
        return;
    else
        rethrow(ME);
    end
end

fprintf('    成功提取 P_final (M_total=%d), config, 和 branch_labels (B=%d)。\n', ...
    length(P_final), length(branch_labels));

%% --- 步骤 4: 确定哈密顿量 (Hamiltonian) ---
hamiltonian_handle = [];
if strcmp(fit_results.fit_mode, 'Doping')
    hamiltonian_handle = @hamiltonian_doping_model;
    fprintf('    检测到 "Doping" 模式。使用 @hamiltonian_doping_model。\n');
elseif strcmp(fit_results.fit_mode, 'Electric Field')
    hamiltonian_handle = @hamiltonian_mos2_model;
    fprintf('    检测到 "Electric Field" 模式。使用 @hamiltonian_mos2_model。\n');
else
    error('未知的 fit_results.fit_mode: "%s"', fit_results.fit_mode);
end

%% --- 步骤 5: Error Bar 计算与诊断 ---
fprintf('\n--> 步骤 4: 正在计算 Error Bars...\n');
fit_results_error_bar = struct();

try
    % --- 检查点 A: Config 文件是否支持 Error Bar ---
    if ~isfield(config, 'is_param_free') || ~isfield(config, 'param_names_in_order')
        fprintf('    警告: Config 文件缺少 "is_param_free" 或 "param_names_in_order" 字段。\n');
        fprintf('    这可能是旧版 config。请确保您使用了 "..._v_errorbar.m" 版的 config 文件。\n');
        error('Config file is not an error bar enabled version.');
    end
    fprintf('    Config 文件已通过检查。\n');

    % --- 检查点 B: 计算基础残差向量 ---
    [residuals_vec, N_points] = calculate_residuals_vector(P_final, ...
        config, final_branches, branch_labels, hamiltonian_handle);
    
    fprintf('    [诊断 1/5] 基础残差:\n');
    fprintf('        数据点总数 (N_points): %d\n', N_points);
    if N_points == 0
        error('数据点为 0。无法计算残差。');
    end
    fprintf('        残差中 NaN 的数量: %d\n', sum(isnan(residuals_vec)));
    fprintf('        残差中 Inf 的数量: %d\n', sum(isinf(residuals_vec)));
    
    if sum(isnan(residuals_vec)) > 0 || sum(isinf(residuals_vec)) > 0
        error('残差向量包含 NaN 或 Inf。雅可比矩阵计算将失败。');
    end

    % --- 检查点 C: 计算雅可比矩阵 ---
    J_full = calculate_jacobian_numerical(P_final, ...
        config, final_branches, branch_labels, hamiltonian_handle, residuals_vec);
    
    fprintf('    [诊断 2/5] 雅可比矩阵 (J_full):\n');
    fprintf('        J_full 维度: %d x %d (N x M_total)\n', size(J_full, 1), size(J_full, 2));
    fprintf('        J_full 中 NaN 的数量: %d\n', sum(isnan(J_full(:))));
    fprintf('        J_full 中 Inf 的数量: %d\n', sum(isinf(J_full(:))));

    if sum(isnan(J_full(:))) > 0 || sum(isinf(J_full(:))) > 0
        error('雅可比矩阵包含 NaN 或 Inf。nlparci 将失败。');
    end

    % --- [V1.1 新增] 稳健估计: 3-Sigma 离群值截断 ---
    fprintf('\n    [诊断 2.5/5] 稳健估计 (Outlier Clipping):\n');
    % 1. 计算当前残差的标准差
    std_residuals = std(residuals_vec);
    fprintf('        残差标准差 (Std Dev): %.4f\n', std_residuals);
    % 2. 定义截断阈值 (例如 1-Sigma)
    sigma_threshold = 0.500; 
    threshold_value = sigma_threshold * std_residuals;
    % 3. 找到那些 *在* 阈值 *以内* 的 "好" 数据点
    %    (我们只保留 |residual| <= 3*std 的点)
    keep_mask = (abs(residuals_vec) <= threshold_value);
    
    N_original = N_points;
    N_outliers = N_original - sum(keep_mask);
    
    fprintf('        阈值 (%.1f-Sigma): +/- %.4f\n', sigma_threshold, threshold_value);
    fprintf('        发现 %d 个离群点 (将被移除)。\n', N_outliers);
    if N_outliers == N_original
        error('3-Sigma 截断移除了所有数据点! 模型完全不拟合。');
    end
    % 4. *** 关键 ***: 
    %    同时过滤 残差向量 (N x 1) 和 雅可比矩阵 (N x M)
    
    residuals_vec = residuals_vec(keep_mask); % <-- 过滤残差
    J_full = J_full(keep_mask, :);            % <-- 过滤雅可比矩阵的 "行"
    % 5. *** 关键 ***:
    %    更新 N_points 变量, 否则自由度计算将出错!
    N_points = length(residuals_vec);
    
    fprintf('        N_points (数据点) 已从 %d 更新为 %d。\n', N_original, N_points);
    % --- 稳健估计结束 ---
    
    
    % --- 检查点 D: 确定自由参数 ---
    is_free = config.is_param_free(:); % 确保是列向量
    M_total = length(P_final);
    M_free = sum(is_free); 

    fprintf('\n    [诊断 3/5] 自由参数:\n');
    fprintf('        自由参数个数 (M_free): %d / %d\n', M_free, M_total);

    if M_free == 0
        error('所有参数都被手动设置为 "fixed" (is_param_free 全为 false)。无法计算 Error Bars。');
    end

    % --- 检查点 E: 自由度 (Degrees of Freedom) ---
    N_dof = N_points - M_free;
    fprintf('    [诊断 4/5] 自由度 (DoF):\n');
    fprintf('        N (数据点) = %d, M (自由参数) = %d\n', N_points, M_free);
    fprintf('        自由度 (N - M) = %d\n', N_dof);
    
    if N_dof <= 0
        fprintf('    *** 警告 ***: 自由度 (N-M) 小于或等于 0。\n');
        fprintf('    这意味着您的自由参数数量 (%d) 大于或等于您的数据点数量 (%d)。\n', M_free, N_points);
        fprintf('    统计上无法计算置信区间。nlparci 预计将返回 NaN。\n');
        % (我们让它继续，以确认它返回 NaN)
    end

    % --- 步骤 5.1: 创建简约模型 (Reduced Model) ---
    P_free = P_final(is_free);
    J_reduced = J_full(:, is_free);

    % --- [V1.2 新增] 诊断 4.5: 计算参数相关性矩阵 ---
    fprintf('\n    [诊断 4.5/5] 参数相关性矩阵 (Correlation Matrix):\n');
    try
        % 1. 计算协方差矩阵 (Covariance Matrix)
        %    (J' * J) 的逆矩阵 
        %    我们使用 J_reduced，因为它只包含自由参数
        cov_matrix = inv(J_reduced' * J_reduced);
    
        % 2. 从协方差矩阵计算相关系数矩阵 (Correlation Matrix)
        %    (需要 Statistics and Machine Learning Toolbox)
        corr_matrix = corrcov(cov_matrix);
    
        % 3. 获取自由参数的名称以便阅读
        all_param_names = config.param_names_in_order;
        % is_free = config.is_param_free(:); % (已在 步骤 D 中定义)
        free_param_names = all_param_names(is_free);
    
        % 4. (最佳) 使用表格显示，清晰易读
        fprintf('    ( 1.0 = 强正相关, -1.0 = 强负相关 )\n');
        corr_table = array2table(corr_matrix, ...
            'RowNames', free_param_names, ...
            'VariableNames', free_param_names);
        disp(corr_table);
    catch ME
        fprintf('    *** 计算相关性矩阵失败: %s ***\n', ME.message);
        fprintf('    (这通常发生在 J_reduced 仍然是病态 (ill-conditioned) 时)\n');
        fprintf('    (可能的原因：自由度 <= 0，或者参数间存在完美共线性)\n');
    end
    % --- 诊断 4.5 结束 ---

    % --- 步骤 5.2: 调用 nlparci ---
    fprintf('    正在调用 nlparci ...\n');
    ci_reduced = nlparci(P_free, residuals_vec, 'jacobian', J_reduced);
    
    fprintf('    [诊断 5/5] nlparci 输出 (ci_reduced):\n');
    fprintf('        ci_reduced 中 NaN 的数量: %d\n', sum(isnan(ci_reduced(:))));
    
    if sum(isnan(ci_reduced(:))) > 0 && N_dof > 0
         fprintf('    *** 诊断信息 ***: nlparci 返回了 NaN，即使自由度 > 0。\n');
         fprintf('    这几乎总是意味着您的简约雅可比矩阵 (J_reduced) 是“秩亏” (Rank Deficient) 的。\n');
         fprintf('    原因: 您的某些“自由”参数在模型中是线性相关的 (例如，您同时拟合 E1 和 E2，但模型只对 E1+E2 敏感)。\n');
         fprintf('    *** 请立刻检查上面的 [诊断 4.5] 相关性矩阵！***\n');
         fprintf('    请检查您的 `is_param_free` 设置，并尝试固定相关性 > |0.99| 的参数。\n');
    end
    
    % --- 步骤 5.3: 处理并保存结果 ---
    ci_matrix_full = NaN(M_total, 2);
    ci_matrix_full(is_free, :) = ci_reduced;
    [std_errors_struct, ci_struct] = process_ci_results(ci_matrix_full, P_final, config);
    
    fit_results.confidence_intervals_matrix = ci_matrix_full;
    fit_results.std_errors_struct = std_errors_struct;
    fit_results.confidence_intervals_struct = ci_struct;
    fit_results.N_data_points = N_points; % <-- 保存的是过滤后的 N
    fit_results.N_data_points_original = N_original; % <-- [V1.1] 保存原始 N
    fit_results.M_free_parameters = M_free;
    fit_results.is_parameter_free = is_free;
    
    fprintf('\n--- 计算完成。--- \n');
    fprintf('标准误差 (Standard Errors +/-):\n');
    disp(std_errors_struct);

    % --- 步骤 5.4: 将 Error Bar 结果保存回 .mat 文件 ---
    save(full_fit_path, 'fit_results');
    fprintf('\n已将计算得到的 Error Bar 结果保存回 (覆盖): \n%s\n', full_fit_path);
    
catch ME
    fprintf('\n--- *** Error Bar 计算失败 *** ---\n');
    fprintf('错误信息: %s\n', ME.message);
    fprintf('在文件: %s, 第 %d 行\n', ME.stack(1).name, ME.stack(1).line);
    fprintf('请检查上面的 [诊断] 信息以定位问题。\n');
end
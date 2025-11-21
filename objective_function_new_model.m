function total_error = objective_function_new_model(P, final_branches, config, V, branch_mapping)
% =========================================================================
%                       objective_function_new_model.m (V2)
%           计算理论模型与实验数据点之间的加权误差（映射版）
%
%   V2 核心改进:
%   - 废除不稳定的能量排序匹配方法。
%   - 使用一个预先定义的 `branch_mapping` 向量来精确、无歧义地匹配
%     实验能支与理论能支，并处理需要忽略的能支。
%   - 【功能说明】本函数可以处理实验数据不完整的情况。例如，如果理论
%     有6个模式，但实验只观测到第1,2,3,5,6模式，只需在交互式标记
%     中将这5条实验能支依次映射到理论编号 [1, 2, 3, 5, 6] 即可。
% =========================================================================
try
    % --- 0. 初始化 ---
    non_empty_indices = find(~cellfun(@isempty, final_branches));
    if isempty(non_empty_indices)
        total_error = Inf; 
        return; 
    end
    
    %% --- 1. 预计算所有k点的理论曲线 ---
    all_k_exp = vertcat(final_branches{non_empty_indices});
    k_union = unique(all_k_exp(:,1));

    % --- V4.3 改动: 根据模型类型调用不同的哈密顿量函数 ---
    model_type = config.model.type;
    if strcmp(model_type, 'Star')
        [E_matrix_theo, Gamma_matrix_theo] = hamiltonian_mos2_model(P, k_union', config, V);
    elseif strcmp(model_type, 'Mixed')
        [E_matrix_theo, Gamma_matrix_theo] = hamiltonian_mixed_model(P, k_union', config, V);
    else
        error('在 objective_function 中遇到未知的模型类型: %s', model_type);
    end
    % --- 改动结束 ---
    num_theo_branches = size(E_matrix_theo, 1);
    
    %% --- 2. 根据映射向量计算加权误差 ---
    total_weighted_error = 0;
    num_branches_to_fit = 0;
    
    for i = 1:length(non_empty_indices)
        exp_branch_idx = non_empty_indices(i);
        theo_branch_idx_to_match = branch_mapping(exp_branch_idx);
        
        if theo_branch_idx_to_match <= 0
            continue;
        end
        
        if theo_branch_idx_to_match > num_theo_branches
            warning('映射关系错误: 尝试匹配理论分支 %d, 但模型只产生了 %d 个分支。', ...
                    theo_branch_idx_to_match, num_theo_branches);
            total_error = Inf;
            return;
        end
        
        num_branches_to_fit = num_branches_to_fit + 1;
        
        exp_branch_points = final_branches{exp_branch_idx};
        k_exp_current = exp_branch_points(:, 1);
        num_points_in_branch = size(exp_branch_points, 1);

        E_theo_interp = interp1(k_union, E_matrix_theo(theo_branch_idx_to_match, :), k_exp_current, 'linear');
        energy_error = sum((exp_branch_points(:, 2) - E_theo_interp).^2) ;%/ num_points_in_branch;
        
        linewidth_error = 0;
        if size(exp_branch_points, 2) >= 3 && config.objective.linewidth_weight > 0
            Gamma_theo_interp = interp1(k_union, Gamma_matrix_theo(theo_branch_idx_to_match, :), k_exp_current, 'linear');
            linewidth_error = sum((exp_branch_points(:, 3) - Gamma_theo_interp).^2) / num_points_in_branch;
        end

        total_weighted_error = total_weighted_error + ...
            (energy_error + config.objective.linewidth_weight * linewidth_error);
    end
    
    %% --- 3. 计算最终平均误差 ---
    if num_branches_to_fit == 0
        warning('没有有效的能支参与拟合，请检查您的能支标记。');
        total_error = Inf;
        return;
    end
    
    total_error = total_weighted_error / num_branches_to_fit;
    
    if isnan(total_error) || ~isreal(total_error)
        total_error = Inf;
    end

catch ME
    fprintf('在目标函数中发生错误: %s\n在文件 %s 的第 %d 行\n', ME.message, ME.stack(1).name, ME.stack(1).line);
    total_error = Inf;
end
end


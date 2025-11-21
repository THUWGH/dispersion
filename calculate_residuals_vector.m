function [all_residuals, N_points] = calculate_residuals_vector(P, config, final_branches, branch_labels, hamiltonian_func)
%
% 目的: 计算 N x 1 的残差“向量”，而不是误差的“平方和”。
% hamiltonian_func 是一个函数句柄 (例如 @hamiltonian_doping_model)

    % V1.2 修复: 删除解包，因为哈密顿量 会自己解包
    % (此 try/catch 块保留)
    try
        % (无操作)
    catch ME
        fprintf('Error unpacking params in residual calculation: %s\n', ME.message);
        all_residuals = Inf; 
        N_points = 0;
        return;
    end

    all_residuals = []; % 初始化一个空向量
    N_points = 0;
    
    % 遍历您标记的 *每一条* 实验能支
    for i = 1:length(branch_labels)
        label = branch_labels(i);
        
        if label == 0
            continue;
        end
        
        % V1.1 修复: 提取 k (第1列) 和 E (第3列)
        exp_k = final_branches{i}(:, 1);
        exp_E = final_branches{i}(:, 3);
        
        % --- 关键逻辑: 与 objective_function 完全一致 ---
        % 1. 调用哈密顿量
        try
            % V1.2 修复: 传递 P (向量)
            [eigvals_all_branches, ~] = feval(hamiltonian_func, P, exp_k, config); 
        catch ME_hamiltonian
            fprintf('*** 哈密顿量函数 (%s) 内部执行失败: ***\n', func2str(hamiltonian_func));
            fprintf('    错误信息: %s\n', ME_hamiltonian.message);
            fprintf('    在文件: %s, 第 %d 行\n', ME_hamiltonian.stack(1).name, ME_hamiltonian.stack(1).line);
            all_residuals = [all_residuals; repmat(Inf, length(exp_k), 1)];
            continue;
        end
        
        % 2. 仅提取实验点对应的 *那一条* 理论能支
        % V1.3 修复: 矩阵维度不匹配。[dims x k_points] -> [k_points x 1]
        model_E = eigvals_all_branches(label, :)'; %
        
        % 3. 计算有符号的残差 (E_actual - E_model)
        current_residuals = exp_E - model_E; %
        
        % 4. 将这些残差附加到主向量上
        all_residuals = [all_residuals; current_residuals];
        
        % --- V1.4 修复: 移除错误的过滤逻辑 ---
        % (之前导致 N_points=252 和 N_residuals=47 不匹配的错误代码已被删除)
        % N_points 现在由 *外部* 脚本 (即 length(all_residuals)) 决定。
        % --- V1.4 结束 ---
    end
    
    % V1.4 修复: 在*最后*计算总点数
    N_points = length(all_residuals);
    
    % 确保输出是列向量
    all_residuals = all_residuals(:);
end
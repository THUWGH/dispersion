function J = calculate_jacobian_numerical(P_final, config, final_branches, branch_labels, hamiltonian_func, r_base)
%
% V4.4 更新: 
% - 读取 config.is_param_free
% - 跳过 (skip) 'false' (固定) 参数的导数计算

    M = length(P_final); % M = 总参数个数
    N = length(r_base);  % N = 数据点总数
    J = zeros(N, M);
    
    epsilon = 1e-6; % 扰动步长
    
    % --- V4.4: 读取“自由参数”标记 ---
    if ~isfield(config, 'is_param_free')
        warning('Config 文件中缺少 "is_param_free" 字段。正在假设所有参数都是自由的。');
        is_free_vector = true(M, 1);
    else
        is_free_vector = config.is_param_free(:); % 确保是列向量
    end

    fprintf('    计算雅可比矩阵 (J): M_total=%d, M_free=%d, N=%d...\n', ...
            M, sum(is_free_vector), N);
            
    for j = 1:M
        % --- V4.4 核心效率提升 ---
        % 如果此参数在 config 中被标记为 'false' (固定),
        % 则完全跳过对它的导数计算。
        % J(:, j) 将保持为全零列，这没问题，
        % 因为它将在 main_mos2.m 中被丢弃。
        if ~is_free_vector(j)
            continue; % <-- 跳过此参数
        end
        % --- 结束 V4.4 提升 ---

        % 1. 创建一个扰动后的参数矢量
        P_perturbed = P_final;
        
        % 2. 计算一个微小的扰动量 delta
        delta = epsilon * abs(P_final(j));
        if delta == 0
            delta = epsilon; 
        end
        
        % 3. 施加扰动
        P_perturbed(j) = P_final(j) + delta;
        
        % 4. 计算扰动后的残差
        [r_perturbed, ~] = calculate_residuals_vector(P_perturbed, ...
            config, final_branches, branch_labels, hamiltonian_func);
            
        % 5. 计算雅可比矩阵的第 j 列 (有限差分)
        if length(r_perturbed) == N
            J(:, j) = (r_perturbed - r_base) / delta;
        else
            J(:, j) = 0;
        end
    end
end
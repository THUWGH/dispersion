function [E_real, E_linewidth] = hamiltonian_doping_model(P, k, config)
% =========================================================================
%                       hamiltonian_doping_model.m (V2)
%                  ("Doping" 模式 - 动态哈密顿量)
%
%   - V2 修正:
%     - 增加了对 "isempty" 的健壮性检查。
%     - 如果在 config 中找到了参数字段(isfield=true)，但其值为空(isempty=true)，
%       程序将抛出明确错误，而不是在计算中静默失败。
%     - 修复了 V1 版本中可能因 [] 值导致矩阵损坏和本征值缺失的Bug。
% =========================================================================

%% --- 1. 解包所有参数 ---
params_free = unpack_params_new_model(P, config); 
params_fixed = config.model.fixed_params;
num_excitons = config.model.num_excitons;
exciton_list = config.model.exciton_list;
total_dim = num_excitons + 1; % 1 Photon + N Excitons

%% --- 2. 循环计算每个k点的哈密顿量 ---
num_k_points = length(k);
E_real_full = zeros(total_dim, num_k_points);
E_linewidth_full = zeros(total_dim, num_k_points);

for i = 1:num_k_points
    k_val = k(i);
    H = zeros(total_dim, total_dim);
    
    % a. 填充光子对角项
    E_C_k = params_free.E_cav_0 + params_free.m_eff * (k_val - params_free.k_shift)^2;
    H(1,1) = E_C_k - 1i * params_free.gamma_cav / 2;
    
    % b. 动态填充激子对角项
    for ex_idx = 1:num_excitons
        matrix_idx = ex_idx + 1;
        ex_name = exciton_list{ex_idx};
        E_name = ['E_' ex_name];
        G_name = ['Gamma_' ex_name];
        
        E_val = [];
        G_val = [];
        
        % --- V2 健壮性检查: 寻找 E_val ---
        if isfield(params_free, E_name)
            E_val = params_free.(E_name);
        elseif isfield(params_fixed, E_name)
            E_val = params_fixed.(E_name);
        end
        
        % --- V2 健壮性检查: 寻找 G_val ---
        if isfield(params_free, G_name)
            G_val = params_free.(G_name);
        elseif isfield(params_fixed, G_name)
            G_val = params_fixed.(G_name);
        end
        
        % --- V2 健壮性检查: 验证值 ---
        if isempty(E_val)
             error('哈密顿量计算错误: 在 config (自由或固定) 中找不到激子 "%s" 的有效能量 (E_%s)。字段可能丢失或为空[]。', ex_name, ex_name);
        end
        if isempty(G_val)
             error('哈密顿量计算错误: 在 config (自由或固定) 中找不到激子 "%s" 的有效线宽 (Gamma_%s)。字段可能丢失或为空[]。', ex_name, ex_name);
        end
        
        H(matrix_idx, matrix_idx) = E_val(1) - 1i * G_val(1) / 2;
    end
    
    % c. 动态填充光子-激子耦合项
    for ex_idx = 1:num_excitons
        matrix_idx = ex_idx + 1;
        ex_name = exciton_list{ex_idx};
        g_name = ['g_' ex_name];
        
        g_val = [];
        
        % --- V2 健壮性检查: 寻找 g_val ---
        if isfield(params_free, g_name)
            g_val = params_free.(g_name);
        elseif isfield(params_fixed, g_name)
            g_val = params_fixed.(g_name);
        end

        % --- V2 健壮性检查: 验证值 ---
        if isempty(g_val)
             error('哈密顿量计算错误: 在 config (自由或固定) 中找不到激子 "%s" 的有效耦合强度 (g_%s)。字段可能丢失或为空[]。', ex_name, ex_name);
        end
        
        H(1, matrix_idx) = g_val(1);
        H(matrix_idx, 1) = g_val(1);
    end
    
    % d. 对角化求解
    eigenvalues = eig(H);
    sorted_eigenvalues = sort(eigenvalues);
    E_real_full(:, i) = real(sorted_eigenvalues);
    E_linewidth_full(:, i) = -2 * imag(sorted_eigenvalues);
end

E_real = E_real_full;
E_linewidth = E_linewidth_full;

end


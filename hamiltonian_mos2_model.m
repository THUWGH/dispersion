function [E_real, E_linewidth] = hamiltonian_mos2_model(P, k, config, V)
% =========================================================================
%                       hamiltonian_mos2_model.m
%                  (Simplified Model: A2s Exciton Removed)
%
%   - [V_star_model]: 更新为“星型耦合”模型。
%     - 所有激子只与光子耦合，激子之间无耦合。
%     - 哈密顿量矩阵被重构。
%
%   - [MODIFIED]:
%     - V~=0 时, IE1 和 IE2 分别使用 g_IE 和 g_IE2 进行耦合。
% =========================================================================

%% --- 1. 解包所有参数 ---
params_free = unpack_params_new_model(P, config);
params_fixed = config.model.fixed_params;

%% --- 2. 循环计算每个k点的哈密顿量 ---
num_k_points = length(k);
if V == 0
    total_dim = 4; % 1 Photon + 3 Excitons (A1s, IE_deg, B)
else
    total_dim = 5; % 1 Photon + 4 Excitons (A1s, IE1, IE2, B)
end

E_real_full = zeros(total_dim, num_k_points);
E_linewidth_full = zeros(total_dim, num_k_points);

for i = 1:num_k_points
    
    %{
    % --- [V_original_model] START: 以下是原始混合耦合模型的代码 ---
    k_val = k(i);
    E_C_k = params_free.E_cav_0 + params_free.m_eff * (k_val - params_free.k_shift)^2;
    Photon_complex = E_C_k - 1i * params_free.gamma_cav / 2;

    if V == 0
        % --- V=0, 4x4 总矩阵 ---
        % 基矢: {|Photon>, |A1s>, |IE_deg>, |B>}
        H = zeros(total_dim, total_dim);
        H(1,1) = Photon_complex;

        H_exciton = zeros(3, 3);
        H_exciton(1,1) = params_fixed.E_A1s - 1i * params_fixed.Gamma_A1s / 2;
        H_exciton(2,2) = params_free.E_IE0 - 1i * params_fixed.Gamma_IE / 2;
        H_exciton(3,3) = params_free.E_B - 1i * params_free.Gamma_B / 2;

        H_exciton(1,2) = params_fixed.W_A1s_IE; H_exciton(2,1) = params_fixed.W_A1s_IE;
        H_exciton(2,3) = params_fixed.W_B_IE;   H_exciton(3,2) = params_fixed.W_B_IE;

        H(2:4, 2:4) = H_exciton;

        H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
        H(1,4) = params_free.g_B;   H(4,1) = params_free.g_B;

    else
        % --- V~=0, 5x5 总矩阵 ---
        % 基矢: {|Photon>, |A1s>, |IE1>, |IE2>, |B>}
        H = zeros(total_dim, total_dim);
        H(1,1) = Photon_complex;

        H_exciton = zeros(4, 4);
        E_IE1 = params_free.E_IE0 + params_free.k_IE * V;
        E_IE2 = params_free.E_IE0 - params_free.k_IE * V;

        H_exciton(1,1) = params_fixed.E_A1s - 1i * params_fixed.Gamma_A1s / 2;
        H_exciton(2,2) = E_IE1 - 1i * params_fixed.Gamma_IE / 2;
        H_exciton(3,3) = E_IE2 - 1i * params_fixed.Gamma_IE / 2;
        H_exciton(4,4) = params_free.E_B - 1i * params_free.Gamma_B / 2;

        H_exciton(1,2) = params_fixed.W_A1s_IE; H_exciton(2,1) = params_fixed.W_A1s_IE;
        H_exciton(1,3) = params_fixed.W_A1s_IE; H_exciton(3,1) = params_fixed.W_A1s_IE;
        H_exciton(2,4) = params_fixed.W_B_IE;   H_exciton(4,2) = params_fixed.W_B_IE;
        H_exciton(3,4) = params_fixed.W_B_IE;   H_exciton(4,3) = params_fixed.W_B_IE;

        H(2:5, 2:5) = H_exciton;

        H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
        H(1,5) = params_free.g_B;   H(5,1) = params_free.g_B;
    end
    % --- [V_original_model] END ---
    %}
    
    % --- [V_star_model] START: 以下是新的星型耦合模型的代码 ---
    k_val = k(i);
    H = zeros(total_dim, total_dim);
    
    % a. 填充对角项 (复数能量)
    E_C_k = params_free.E_cav_0 + params_free.m_eff * (k_val - params_free.k_shift)^2;
    H(1,1) = E_C_k - 1i * params_free.gamma_cav / 2;
    
    if V == 0
        % 基矢: {|Photon>, |A1s>, |IE_deg>, |B>}
        H(2,2) = params_fixed.E_A1s - 1i * params_fixed.Gamma_A1s / 2;
        H(3,3) = params_free.E_IE0 - 1i * params_fixed.Gamma_IE / 2;
        H(4,4) = params_free.E_B - 1i * params_free.Gamma_B / 2;
        
        % b. 填充非对角耦合项 (所有激子只与光子耦合)
        H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
        H(1,3) = params_free.g_IE;  H(3,1) = params_free.g_IE; % V=0, g_IE 用于 IE_deg
        H(1,4) = params_free.g_B;   H(4,1) = params_free.g_B;
        
    else % V ~= 0
        % 基矢: {|Photon>, |A1s>, |IE1>, |IE2>, |B>}
        E_IE1 = params_free.E_IE0 + params_free.k_IE * V;
        E_IE2 = params_free.E_IE0 - params_free.k_IE * V;
        
        H(2,2) = params_fixed.E_A1s - 1i * params_fixed.Gamma_A1s / 2;
        H(3,3) = E_IE1 - 1i * params_fixed.Gamma_IE / 2;
        H(4,4) = E_IE2 - 1i * params_fixed.Gamma_IE / 2;
        H(5,5) = params_free.E_B - 1i * params_free.Gamma_B / 2;
        
        % b. 填充非对角耦合项 (所有激子只与光子耦合)
        H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
        
        % --- [MODIFIED] g_IE 用于 IE1, g_IE2 用于 IE2 ---
        H(1,3) = params_free.g_IE;  H(3,1) = params_free.g_IE;  % 光子-IE1耦合
        H(1,4) = params_free.g_IE2; H(4,1) = params_free.g_IE2; % 光子-IE2耦合
        % --- [MODIFIED] 结束 ---
        
        H(1,5) = params_free.g_B;   H(5,1) = params_free.g_B;
    end
    % --- [V_star_model] END ---

    eigenvalues = eig(H);
    sorted_eigenvalues = sort(eigenvalues);
    E_real_full(:, i) = real(sorted_eigenvalues);
    E_linewidth_full(:, i) = -2 * imag(sorted_eigenvalues);
end

E_real = E_real_full;
E_linewidth = E_linewidth_full;

end

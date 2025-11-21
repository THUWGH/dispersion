function [E_real, E_linewidth] = hamiltonian_mixed_model(P, k, config, V)
% =========================================================================
%                       hamiltonian_mixed_model.m (V2 - Revised)
%         构建并求解混合耦合模型的哈密顿量
%
%   V2 核心改动:
%   - 移除 A2s 激子态，矩阵维度相应减小。
%   - 当 V~=0 时，使用四个独立的耦合参数 (W_A1s_IE1, W_A1s_IE2,
%     W_B_IE1, W_B_IE2) 来实现非对称耦合。
% =========================================================================
% =========================================================================
%                       hamiltonian_mixed_model.m (V3)
%
%   V3 核心改动:
%   - 智能耦合: 在 V~=0 时，会检查是否存在 W_A1s_IE2 等参数。
%   - 如果存在，则执行非对称耦合计算。
%   - 如果不存在，则自动使用 W_A1s_IE1 的值代替，执行对称耦合计算。
% =========================================================================
%% --- 1. 解包所有参数 ---
params_free = unpack_params_new_model(P, config); 
params_fixed = config.model.fixed_params;
% (移除了 g_A2s 的计算)

%% --- 2. 循环计算每个k点的哈密顿量 ---
num_k_points = length(k);

% 根据电压判断哈密顿量的维度 (已移除A2s)
if V == 0
    total_dim = 4; % V=0: 1光子 + 3个激子态 (A1s, IE_deg, B)
else
    total_dim = 5; % V~=0: 1光子 + 4个激子态 (A1s, IE1, IE2, B)
end

E_real_full = zeros(total_dim, num_k_points);
E_linewidth_full = zeros(total_dim, num_k_points);

for i = 1:num_k_points
    k_val = k(i);

    E_C_k = params_free.E_cav_0 + params_free.m_eff * (k_val - params_free.k_shift)^2;
    Photon_complex = E_C_k - 1i * params_free.gamma_cav / 2;

    H = zeros(total_dim, total_dim);
    H(1,1) = Photon_complex;
    
    if V == 0
        % --- 情况一: V=0, 4x4总矩阵 ---
        % 基矢: {|Photon>, |A1s>, |IE_deg>, |B>}
        H_exciton = zeros(3, 3);
        H_exciton(1,1) = params_fixed.E_A1s - 1i * params_fixed.Gamma_A1s / 2;
        H_exciton(2,2) = params_free.E_IE0  - 1i * params_fixed.Gamma_IE / 2;
        H_exciton(3,3) = params_free.E_B    - 1i * params_free.Gamma_B / 2;

        % 简并情况下，默认使用 IE1 的耦合参数
        H_exciton(1,2) = params_free.W_A1s_IE1; H_exciton(2,1) = params_free.W_A1s_IE1;
        H_exciton(2,3) = params_free.W_B_IE1;   H_exciton(3,2) = params_free.W_B_IE1;

        H(2:4, 2:4) = H_exciton;

        % 填充光-物质耦合 (无A2s)
        H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
        H(1,4) = params_free.g_B;   H(4,1) = params_free.g_B;

    else % V ~= 0
        % --- 情况二: V~=0, 5x5总矩阵 ---
        % 基矢: {|Photon>, |A1s>, |IE1>, |IE2>, |B>}
        H_exciton = zeros(4, 4);
        E_IE1 = params_free.E_IE0 + params_free.k_IE * V;
        E_IE2 = params_free.E_IE0 - params_free.k_IE * V;

        H_exciton(1,1) = params_fixed.E_A1s - 1i * params_fixed.Gamma_A1s / 2;
        H_exciton(2,2) = E_IE1 - 1i * params_fixed.Gamma_IE / 2;
        H_exciton(3,3) = E_IE2 - 1i * params_fixed.Gamma_IE / 2;
        H_exciton(4,4) = params_free.E_B - 1i * params_free.Gamma_B / 2;

% --- V3 核心修改: 智能判断耦合模式 ---
    H_exciton(1,2) = params_free.W_A1s_IE1; H_exciton(2,1) = params_free.W_A1s_IE1; % A1s <-> IE1
    H_exciton(2,4) = params_free.W_B_IE1;   H_exciton(4,2) = params_free.W_B_IE1;   % IE1 <-> B
    
    if isfield(params_free, 'W_A1s_IE2')
        % --- 非对称模式: W...IE2 是独立的自由参数 ---
        H_exciton(1,3) = params_free.W_A1s_IE2; H_exciton(3,1) = params_free.W_A1s_IE2; % A1s <-> IE2
        H_exciton(3,4) = params_free.W_B_IE2;   H_exciton(4,3) = params_free.W_B_IE2;   % IE2 <-> B
    else
        % --- 对称模式: W...IE2 不存在，强制使其等于 W...IE1 ---
        H_exciton(1,3) = params_free.W_A1s_IE1; H_exciton(3,1) = params_free.W_A1s_IE1; % A1s <-> IE2
        H_exciton(3,4) = params_free.W_B_IE1;   H_exciton(4,3) = params_free.W_B_IE1;   % IE2 <-> B
    end
    % --- 修改结束 ---
        H(2:5, 2:5) = H_exciton;

        % 填充光-物质耦合 (无A2s)
        H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
        H(1,5) = params_free.g_B;   H(5,1) = params_free.g_B;
    end

    % --- c. 对角化求解本征值 ---
    eigenvalues = eig(H);
    sorted_eigenvalues = sort(eigenvalues);
    E_real_full(:, i) = real(sorted_eigenvalues);
    E_linewidth_full(:, i) = -2 * imag(sorted_eigenvalues);
end

E_real = E_real_full;
E_linewidth = E_linewidth_full;

end
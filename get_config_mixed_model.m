function config = get_config_mixed_model()
% =========================================================================
%                         get_config_mixed_model.m (V3)
%
%   V3 核心改动:
%   - 新增耦合对称性开关: config.model.symmetric_IE_coupling。
%   - 用户可通过设置此开关 (true/false) 来决定是进行对称耦合拟合
%     (W...IE2 = W...IE1) 还是非对称拟合 (W...IE2, W...IE1 独立)。
%   - 配置文件会根据开关状态，动态定义需要优化的自由参数。
% =========================================================================

%% --- !! 用户可调开关 (User-Adjustable Switch) !! ---
% 设置为 true:  强制 IE1 和 IE2 的耦合强度相等 (对称耦合)。
%              此时只会拟合 W_A1s_IE1 和 W_B_IE1 这 2 个参数。
% 设置为 false: IE1 和 IE2 的耦合强度可独立变化 (非对称耦合)。
%              此时会拟合 W_A1s_IE1, W_A1s_IE2, W_B_IE1, W_B_IE2 全部 4 个参数。
config.model.symmetric_IE_coupling =false; % <--- 在这里切换 true 或 false

%% --- 1. 模型维度与基础定义 ---
config.model.num_excitons = 4;

%% --- 2. 优化器参数 ---
config.optimizer.ga_pop_size = 500;
config.optimizer.ga_max_gen = 350;
config.optimizer.fmin_max_evals = 10000;
config.optimizer.use_parallel = true;

%% --- 3. 定义待优化的【自由参数】 ---
params = struct(...
    'name', {}, 'initial_guess', {}, 'lb', {}, 'ub', {}, 'length', {} ...
);

% === a & b: 光子和光-物质耦合参数 (无变化) ===
params(end+1) = struct('name', 'E_cav_0',   'initial_guess', 1.96,  'lb', 1.95, 'ub', 2.15, 'length', 1);
params(end+1) = struct('name', 'm_eff',     'initial_guess', 0.65,   'lb', 0.62,  'ub', 0.90,  'length', 1);
params(end+1) = struct('name', 'gamma_cav', 'initial_guess', 0.015, 'lb', 0.005,'ub', 0.025,'length', 1);
params(end+1) = struct('name', 'k_shift',   'initial_guess', 0.0,   'lb', -0.5, 'ub', 0.5,  'length', 1);
params(end+1) = struct('name', 'g_A1s', 'initial_guess', 0.025, 'lb', -0.20, 'ub', 0.2, 'length', 1);
params(end+1) = struct('name', 'g_B',   'initial_guess', 0.04,  'lb', -0.20, 'ub', 0.2, 'length', 1);

% === c. 激子-激子耦合参数 (根据开关键控) ===
if config.model.symmetric_IE_coupling
    fprintf('[Config] 对称耦合模式已启用 (W...IE2 = W...IE1)。\n');
    % --- 对称模式: 只定义 IE1 的耦合参数 ---
    params(end+1) = struct('name', 'W_A1s_IE1', 'initial_guess', 0.005, 'lb', -0.5, 'ub', 0.5, 'length', 1);
    params(end+1) = struct('name', 'W_B_IE1',   'initial_guess', 0.01,  'lb', -0.5, 'ub', 0.5, 'length', 1);
else
    fprintf('[Config] 非对称耦合模式已启用 (W...IE1 和 W...IE2 独立)。\n');
    % --- 非对称模式: 定义全部 4 个耦合参数 ---
    params(end+1) = struct('name', 'W_A1s_IE1', 'initial_guess', 0.005, 'lb', -0, 'ub', 0, 'length', 1);
    params(end+1) = struct('name', 'W_A1s_IE2', 'initial_guess', 0.005, 'lb', -0, 'ub', 0, 'length', 1);
    params(end+1) = struct('name', 'W_B_IE1',   'initial_guess', 0.03,  'lb', -1, 'ub', 1, 'length', 1);
    params(end+1) = struct('name', 'W_B_IE2',   'initial_guess', 0.03,  'lb', -1, 'ub', 1, 'length', 1);
end

% === d. 激子自身能量和线宽 (无变化) ===
params(end+1) = struct('name', 'E_B', 'initial_guess', 2.10, 'lb', 2.08, 'ub', 2.12, 'length', 1);
params(end+1) = struct('name', 'Gamma_B', 'initial_guess', 0.006, 'lb', 0.004, 'ub', 0.020, 'length', 1);
params(end+1) = struct('name', 'E_IE0', 'initial_guess', 2.02, 'lb', 1.99, 'ub', 2.06, 'length', 1);
params(end+1) = struct('name', 'k_IE', 'initial_guess', -0.019, 'lb', -0.022, 'ub', -0.016, 'length', 1);

config.model.params_definition = params;

%% --- 4. 定义模型中【真正固定】的参数 ---
fixed = struct();
fixed.E_A1s = 1.9295;
fixed.Gamma_A1s = 0.0162;
fixed.Gamma_IE  = 0.0155;
config.model.fixed_params = fixed;

%% --- 5. 目标函数与拟合策略配置 ---
config.objective.linewidth_weight = 0;

end
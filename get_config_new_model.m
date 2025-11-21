function config = get_config_new_model()
% =========================================================================
%                         get_config_new_model.m
%                  (Simplified Model: A2s Exciton Removed)
%
%   - 移除了所有与 A2s 激子相关的参数 (能量, 线宽, 面积比)。
%   - 模型现在只包含 A1s, IE, 和 B 激子。
%   - [V_star_model]: 更新为“星型耦合”模型配置。
%
%   - [MODIFIED]:
%     - g_IE 现在用于 V=0 (IE_deg) 和 V~=0 (IE1) 的耦合。
%     - 新增 g_IE2, 仅用于 V~=0 (IE2) 的耦合。
% =========================================================================

%% --- 1. 模型维度与基础定义 ---
% 新模型: 1光子 + 4个激子态 (A1s, IE1, IE2, B)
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

% === a. 核心自由参数 ===
params(end+1) = struct('name', 'E_cav_0',   'initial_guess', 1.94,  'lb', 1.92, 'ub', 2.15, 'length', 1);
params(end+1) = struct('name', 'm_eff',     'initial_guess', 0.85,  'lb', 0.59,  'ub', 0.62,  'length', 1);
params(end+1) = struct('name', 'gamma_cav', 'initial_guess', 0.015, 'lb', 0.005, 'ub', 0.02, 'length', 1);
params(end+1) = struct('name', 'k_shift',   'initial_guess', 0.02,  'lb', -0.5, 'ub', 0.5,  'length', 1);
params(end+1) = struct('name', 'g_A1s', 'initial_guess', 0.025, 'lb', 0, 'ub', 0.1, 'length', 1);
params(end+1) = struct('name', 'g_B',   'initial_guess', 0.04, 'lb', 0.01, 'ub', 0.1, 'length', 1);

% --- [MODIFIED] g_IE 用于 (IE_deg / IE1), 新增 g_IE2 用于 (IE2) ---
params(end+1) = struct('name', 'g_IE',  'initial_guess', 0.01, 'lb', 0, 'ub', 0.05, 'length', 1);
params(end+1) = struct('name', 'g_IE2', 'initial_guess', 0.01, 'lb', 0, 'ub', 0.05, 'length', 1);
% --- [MODIFIED] 结束 ---


% === b. 准固定参数 ===
params(end+1) = struct('name', 'E_B', 'initial_guess', 2.18, 'lb', 2.08, 'ub', 2.11, 'length', 1);
params(end+1) = struct('name', 'Gamma_B', 'initial_guess', 0.00656, 'lb', 0.005, 'ub', 0.007, 'length', 1);
params(end+1) = struct('name', 'E_IE0', 'initial_guess', 2.00, 'lb', 1.99, 'ub', 2.06, 'length', 1);
params(end+1) = struct('name', 'k_IE', 'initial_guess', -0.0198, 'lb', -0.021, 'ub', -0.017, 'length', 1);

config.model.params_definition = params;

%% --- 4. 定义模型中【真正固定】的参数 ---
fixed = struct();
fixed.E_A1s = 1.9295;
fixed.Gamma_A1s = 0.0162;
fixed.Gamma_IE  = 0.0155;

% [V_star_model] 移除: 在星型耦合模型中，激子之间不再有直接耦合。
% fixed.W_A1s_IE = 0.005;
% fixed.W_B_IE   = 0.033;

config.model.fixed_params = fixed;

%% --- 5. 目标函数与拟合策略配置 ---
config.objective.linewidth_weight = 0;

end

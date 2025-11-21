function config = get_config_doping_4X()
% =========================================================================
%                         get_config_doping_4X.m (V3)
%                  ("Doping" 模式 - 4激子模型配置)
%
%   - V3 更新:
%     - 根据用户需求，将 E_A1s_N (中性A激子能量) 移回到自由参数。
%     - 现在 E_A1s_N 和 g_A1s_N 都是自由拟合参数。
%   - 物理模型: 1 光子 + 4 激子
%   - 激子列表: [A1s (中性), A1s (带电/Trion), B (中性), IE (层间)]
% =========================================================================

%% --- 1. 模型维度与基础定义 ---
config.model.num_excitons = 4;
config.model.exciton_list = {'A1s_N', 'A1s_T', 'B', 'IE'};
config.model.exciton_names_plot = {'Bare A1s (Neutral)', 'Bare A1s (Trion)', 'Bare B', 'Bare IE'};
config.config_function_handle = @get_config_doping_4X; % 用于错误提示

%% --- 2. 优化器参数 ---
config.optimizer.ga_pop_size = 500;
config.optimizer.ga_max_gen = 350;
config.optimizer.fmin_max_evals = 10000;
config.optimizer.use_parallel = true;

%% --- 3. 定义待优化的【自由参数】 ---
params = struct(...
    'name', {}, 'initial_guess', {}, 'lb', {}, 'ub', {}, 'length', {} ...
);

% === a. 光子参数 ===
params(end+1) = struct('name', 'E_cav_0',   'initial_guess', 1.94,  'lb', 1.92, 'ub', 2.15, 'length', 1);
params(end+1) = struct('name', 'm_eff',     'initial_guess', 0.85,  'lb', 0.5,  'ub', 1.2,  'length', 1);
params(end+1) = struct('name', 'gamma_cav', 'initial_guess', 0.015, 'lb', 0.005, 'ub', 0.05, 'length', 1);
params(end+1) = struct('name', 'k_shift',   'initial_guess', 0.0,   'lb', -0.5, 'ub', 0.5,  'length', 1);

% === b. 激子能量 (自由) ===
% --- V3 修改: E_A1s_N 从 "固定" 移到 "自由" ---
params(end+1) = struct('name', 'E_A1s_N', 'initial_guess', 1.93, 'lb', 1.90, 'ub', 1.95, 'length', 1);
% --- 修改结束 ---
params(end+1) = struct('name', 'E_A1s_T', 'initial_guess', 1.91, 'lb', 1.88, 'ub', 1.93, 'length', 1);
params(end+1) = struct('name', 'E_B',     'initial_guess', 2.08, 'lb', 2.06, 'ub', 2.11, 'length', 1);
params(end+1) = struct('name', 'E_IE',    'initial_guess', 2.00, 'lb', 1.98, 'ub', 2.05, 'length', 1);

% === c. 激子耦合强度 (自由) ===
params(end+1) = struct('name', 'g_A1s_N', 'initial_guess', 0.025, 'lb', 0.01, 'ub', 0.1, 'length', 1);
params(end+1) = struct('name', 'g_A1s_T', 'initial_guess', 0.020, 'lb', 0.01, 'ub', 0.1, 'length', 1);
params(end+1) = struct('name', 'g_B',     'initial_guess', 0.030, 'lb', 0.01, 'ub', 0.1, 'length', 1);
params(end+1) = struct('name', 'g_IE',    'initial_guess', 0.010, 'lb', 0.0,  'ub', 0.05, 'length', 1);

config.model.params_definition = params;

%% --- 4. 定义模型中【真正固定】的参数 ---
fixed = struct();
% --- V3 修改: E_A1s_N 已被移走 ---
fixed.Gamma_A1s_N = 0.016;    % 中性A激子线宽
fixed.Gamma_A1s_T = 0.018;    % 带电A激子线宽
fixed.Gamma_B  = 0.015;       % B激子线宽
fixed.Gamma_IE = 0.015;       % IE激子线宽

config.model.fixed_params = fixed;

%% --- 5. 目标函数与拟合策略配置 ---
config.objective.linewidth_weight = 0; 

end


function config = get_config_doping_2X()
% =========================================================================
%                         get_config_doping_2X.m
%                  ("Doping" 模式 - 2激子模型配置)
%
%   - 物理模型: 1 光子 + 2 激子
%   - 激子列表: [A1s (中性), B (中性)]
%   - 假设: IE 和 A1s-Trion 激子已淬灭或不可见
% =========================================================================

%% --- 1. 模型维度与基础定义 ---
config.model.num_excitons = 2;
% 定义激子名称
config.model.exciton_list = {'A1s_N', 'B'};
% 定义激子在绘图时的显示名称
config.model.exciton_names_plot = {'Bare A1s (Neutral)', 'Bare B'};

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
params(end+1) = struct('name', 'E_B', 'initial_guess', 2.10, 'lb', 2.08, 'ub', 2.12, 'length', 1);

% === c. 激子耦合强度 (自由) ===
params(end+1) = struct('name', 'g_A1s_N', 'initial_guess', 0.025, 'lb', 0.01, 'ub', 0.1, 'length', 1);
params(end+1) = struct('name', 'g_B',     'initial_guess', 0.030, 'lb', 0.01, 'ub', 0.1, 'length', 1);

config.model.params_definition = params;

%% --- 4. 定义模型中【真正固定】的参数 ---
fixed = struct();
fixed.E_A1s_N = 1.9295;       % 中性A激子能量固定
fixed.Gamma_A1s_N = 0.016;    % 中性A激子线宽
fixed.Gamma_B  = 0.015;       % B激子线宽
% (无 IE, A1s_T 参数)

config.model.fixed_params = fixed;

%% --- 5. 目标函数与拟合策略配置 ---
config.objective.linewidth_weight = 0;

end

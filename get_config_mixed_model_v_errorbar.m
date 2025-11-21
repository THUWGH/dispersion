function config = get_config_mixed_model_v_errorbar()
% =========================================================================
%                         get_config_mixed_model_v_errorbar.m (V4)
%
%   V4 (Error Bar 版):
%   - 新增 'param_names_in_order' 列表
%   - 新增 'is_param_free' 逻辑向量
%   - !! 关键: 这两个列表被移入 if/else 块中，以匹配动态参数 !!
%
%   V3 核心改动:
%   - 新增耦合对称性开关: config.model.symmetric_IE_coupling。
% =========================================================================

%% --- !! 用户可调开关 (User-Adjustable Switch) !! ---
config.model.symmetric_IE_coupling = false; % <--- 在这里切换 true 或 false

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
% 索引 1
params(end+1) = struct('name', 'E_cav_0',   'initial_guess', 1.96,  'lb', 1.95, 'ub', 2.15, 'length', 1);
% 索引 2
params(end+1) = struct('name', 'm_eff',     'initial_guess', 0.65,   'lb', 0.62,  'ub', 0.90,  'length', 1);
% 索引 3
params(end+1) = struct('name', 'gamma_cav', 'initial_guess', 0.015, 'lb', 0.005,'ub', 0.025,'length', 1);
% 索引 4
params(end+1) = struct('name', 'k_shift',   'initial_guess', 0.0,   'lb', -0.5, 'ub', 0.5,  'length', 1);
% 索引 5
params(end+1) = struct('name', 'g_A1s', 'initial_guess', 0.025, 'lb', -0.20, 'ub', 0.2, 'length', 1);
% 索引 6
params(end+1) = struct('name', 'g_B',   'initial_guess', 0.04,  'lb', -0.20, 'ub', 0.2, 'length', 1);

% === c. 激子-激子耦合参数 (根据开关键控) ===
if config.model.symmetric_IE_coupling
    fprintf('[Config] 对称耦合模式已启用 (W...IE2 = W...IE1)。\n');
    % --- 对称模式: 只定义 IE1 的耦合参数 ---
    % 索引 7
    params(end+1) = struct('name', 'W_A1s_IE1', 'initial_guess', 0.005, 'lb', -0.5, 'ub', 0.5, 'length', 1);
    % 索引 8
    params(end+1) = struct('name', 'W_B_IE1',   'initial_guess', 0.01,  'lb', -0.5, 'ub', 0.5, 'length', 1);
    
    % === d. 激子自身能量和线宽 (无变化) ===
    % 索引 9
    params(end+1) = struct('name', 'E_B', 'initial_guess', 2.10, 'lb', 2.08, 'ub', 2.12, 'length', 1);
    % 索引 10
    params(end+1) = struct('name', 'Gamma_B', 'initial_guess', 0.006, 'lb', 0.004, 'ub', 0.020, 'length', 1);
    % 索引 11
    params(end+1) = struct('name', 'E_IE0', 'initial_guess', 2.02, 'lb', 1.99, 'ub', 2.06, 'length', 1);
    % 索引 12
    params(end+1) = struct('name', 'k_IE', 'initial_guess', -0.019, 'lb', -0.022, 'ub', -0.016, 'length', 1);

    % =========================================================================
    % === V4 (Error Bar) [对称模式] 参数列表 ===
    % =========================================================================
    config.param_names_in_order = { ...
        'E_cav_0', 'm_eff', 'gamma_cav', 'k_shift', 'g_A1s', 'g_B', ... % 1-6
        'W_A1s_IE1', 'W_B_IE1', ...                                    % 7-8
        'E_B', 'Gamma_B', 'E_IE0', 'k_IE' ...                          % 9-12
    };
    config.is_param_free = [ ...
        true, true, true, true, true, true, ... % 1-6
        true, true, ...                         % 7-8
        true, true, true, true ...              % 9-12
    ];
    % =========================================================================
    
else
    fprintf('[Config] 非对称耦合模式已启用 (W...IE1 和 W...IE2 独立)。\n');
    % --- 非对称模式: 定义全部 4 个耦合参数 ---
    % 索引 7
    params(end+1) = struct('name', 'W_A1s_IE1', 'initial_guess', 0.005, 'lb', -0, 'ub', 0, 'length', 1);
    % 索引 8
    params(end+1) = struct('name', 'W_A1s_IE2', 'initial_guess', 0.005, 'lb', -0, 'ub', 0, 'length', 1);
    % 索引 9
    params(end+1) = struct('name', 'W_B_IE1',   'initial_guess', 0.03,  'lb', -1, 'ub', 1, 'length', 1);
    % 索引 10
    params(end+1) = struct('name', 'W_B_IE2',   'initial_guess', 0.03,  'lb', -1, 'ub', 1, 'length', 1);

    % === d. 激子自身能量和线宽 (无变化) ===
    % 索引 11
    params(end+1) = struct('name', 'E_B', 'initial_guess', 2.10, 'lb', 2.08, 'ub', 2.12, 'length', 1);
    % 索引 12
    params(end+1) = struct('name', 'Gamma_B', 'initial_guess', 0.006, 'lb', 0.004, 'ub', 0.020, 'length', 1);
    % 索引 13
    params(end+1) = struct('name', 'E_IE0', 'initial_guess', 2.02, 'lb', 1.99, 'ub', 2.06, 'length', 1);
    % 索引 14
    params(end+1) = struct('name', 'k_IE', 'initial_guess', -0.019, 'lb', -0.022, 'ub', -0.016, 'length', 1);

    % =========================================================================
    % === V4 (Error Bar) [非对称模式] 参数列表 ===
    % =========================================================================
    config.param_names_in_order = { ...
        'E_cav_0', 'm_eff', 'gamma_cav', 'k_shift', 'g_A1s', 'g_B', ... % 1-6
        'W_A1s_IE1', 'W_A1s_IE2', 'W_B_IE1', 'W_B_IE2', ...            % 7-10
        'E_B', 'Gamma_B', 'E_IE0', 'k_IE' ...                          % 11-14
    };
    config.is_param_free = [ ...
        true, true, true, true, true, true, ... % 1-6
        true, true, true, true, ...             % 7-10 (!! 请您注意: W_A1s_IE1/2 的 lb/ub 均为0, 它们会被自动检测为"固定", 除非您修改它们的 lb/ub !!)
        true, true, true, true ...              % 11-14
    ];
    % =========================================================================
end

config.model.params_definition = params;

%% --- 4. 定义模型中【真正固定】的参数 ---
fixed = struct();
fixed.E_A1s = 1.9295;
fixed.Gamma_A1s = 0.0162;
fixed.Gamma_IE  = 0.0155;
config.model.fixed_params = fixed;

%% --- 5. 目标函数与拟合策略配置 ---
config.objective.linewidth_weight = 0;

% --- 6. (可选) 自动检查，防止出错 ---
if length(config.is_param_free) ~= length(config.param_names_in_order)
    error('Config Error (mixed_model): "is_param_free" 与 "param_names_in_order" 长度不匹配!');
end
if length(config.is_param_free) ~= length(config.model.params_definition)
     error('Config Error (mixed_model): "is_param_free" 与 "params_definition" 长度不匹配!');
end

end
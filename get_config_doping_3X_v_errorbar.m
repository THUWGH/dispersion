function config = get_config_doping_3X_v_errorbar()
% =========================================================================
%                         get_config_doping_3X_v_errorbar.m (V3)
%
%   - V3 (Error Bar 版):
%     - 新增 'param_names_in_order' 列表
%     - 新增 'is_param_free' 逻辑向量，用于手动控制 Error Bar 计算
%   - V2 更新:
%     - 将所有激子能量 (E_A1s) 和线宽 (Gamma_...) 从 "固定" 移至 "自由"
% =========================================================================

%% --- 1. 模型维度与基础定义 ---
config.model.num_excitons = 3;
config.model.exciton_list = {'A1s', 'IE', 'B'};
config.model.exciton_names_plot = {' A1s ', ' IE', 'Bare B'};
config.config_function_handle = @get_config_doping_3X_v_errorbar; 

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
% 索引 1
params(end+1) = struct('name', 'E_cav_0',   'initial_guess', 1.94,  'lb', 1.92, 'ub', 2.15, 'length', 1);
% 索引 2
params(end+1) = struct('name', 'm_eff',     'initial_guess', 0.85,  'lb', 0.65,  'ub', 1.0,  'length', 1);
% 索引 3
params(end+1) = struct('name', 'gamma_cav', 'initial_guess', 0.0, 'lb', 0.00, 'ub', 0.0, 'length', 1);
% 索引 4
params(end+1) = struct('name', 'k_shift',   'initial_guess', 0.0,   'lb', -0.5, 'ub', 0.5,  'length', 1);

% === b. 激子能量 (自由) ===
% 索引 5
params(end+1) = struct('name', 'E_A1s', 'initial_guess', 1.9295,'lb', 1.88, 'ub', 1.95, 'length', 1);
% 索引 6
params(end+1) = struct('name', 'E_IE', 'initial_guess', 1.995, 'lb', 1.96, 'ub', 2.05, 'length', 1);
% 索引 7
params(end+1) = struct('name', 'E_B',     'initial_guess', 2.10, 'lb', 2.08, 'ub', 2.12, 'length', 1);

% === c. 激子耦合强度 (自由) ===
% 索引 8
params(end+1) = struct('name', 'g_A1s', 'initial_guess', 0.025, 'lb', 0.005, 'ub', 0.1, 'length', 1);
% 索引 9
params(end+1) = struct('name', 'g_IE', 'initial_guess', 0.010, 'lb', 0.00, 'ub', 0.1, 'length', 1);
% 索引 10
params(end+1) = struct('name', 'g_B',     'initial_guess', 0.030, 'lb', 0.01, 'ub', 0.1, 'length', 1);

% === d. 激子线宽 (自由) ---
% 索引 11
params(end+1) = struct('name', 'Gamma_A1s', 'initial_guess', 0.0, 'lb', 0.00, 'ub', 0.0, 'length', 1);
% 索引 12
params(end+1) = struct('name', 'Gamma_IE', 'initial_guess', 0.0, 'lb', 0.00, 'ub', 0.0, 'length', 1);
% 索引 13
params(end+1) = struct('name', 'Gamma_B',     'initial_guess', 0.0, 'lb', 0.00, 'ub', 0.0, 'length', 1);

config.model.params_definition = params;

%% --- 4. 定义模型中【真正固定】的参数 ---
fixed = struct();
config.model.fixed_params = fixed;

%% --- 5. 目标函数与拟合策略配置 ---
config.objective.linewidth_weight = 0; 

% =========================================================================
% === V3 (Error Bar) 新增: 参数顺序和自由度开关 ===
% =========================================================================

% --- 5a. 参数顺序列表 (必须与上面 params(end+1) 的顺序完全一致) ---
config.param_names_in_order = { ...
    'E_cav_0', ...   % 1
    'm_eff', ...     % 2
    'gamma_cav', ... % 3
    'k_shift', ...   % 4
    'E_A1s', ...     % 5
    'E_IE', ...      % 6
    'E_B', ...       % 7
    'g_A1s', ...     % 8
    'g_IE', ...      % 9
    'g_B', ...       % 10
    'Gamma_A1s', ... % 11
    'Gamma_IE', ...  % 12
    'Gamma_B' ...    % 13
};

% --- 5b. 参数自由度开关 (true = 自由, false = 固定) ---
% (!! 请您根据需要手动修改这里的 true/false !!)
% (!! 这里的顺序也必须与上面完全一致 !!)
config.is_param_free = [ ...
    false, ...   % 1. E_cav_0
    false, ...   % 2. m_eff
    false, ...   % 3. gamma_cav
    false, ...   % 4. k_shift
    false, ...   % 5. E_A1s
    false, ...   % 6. E_IE
    false, ...   % 7. E_B
    true, ...   % 8. g_A1s
    true, ...   % 9. g_IE
    true, ...   % 10. g_B
    false, ...   % 11. Gamma_A1s
    false, ...   % 12. Gamma_IE
    false ...    % 13. Gamma_B
];

% --- 5c. (可选) 自动检查，防止出错 ---
if length(config.is_param_free) ~= length(config.param_names_in_order)
    error('Config Error (doping_3X): "is_param_free" 与 "param_names_in_order" 长度不匹配!');
end
if length(config.is_param_free) ~= length(config.model.params_definition)
     error('Config Error (doping_3X): "is_param_free" 与 "params_definition" 长度不匹配!');
end
% =========================================================================

end
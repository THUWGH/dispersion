% =========================================================================
%                  模型拟合 - 主控脚本 (MoS2版 V4.6 - Error Bar)
%
%   V4.6 更新 (基于 V4.5):
%   - *** 关键修复 ***
%   - 在步骤 4 保存 fit_results 之前，
%     新增: `fit_results.branch_mapping = branch_mapping;`
%   - 此修复使得 Error Bar 可以在拟合后被独立计算。
% =========================================================================
clear; close all; clc;

fprintf('--- 欢迎使用MoS2激子-极化激元模型拟合程序 (V4.6 - Error Bar 版) ---\n\n');

%% --- 步骤 1: 加载已提取的数据点文件 ---
fprintf('--> 步骤 1: 请选择您之前保存的 `_extracted_points.mat` 文件...\n');
[points_fileName, points_filePath] = uigetfile('*.mat', '请选择已提取的数据点文件');
if isequal(points_fileName, 0), disp('用户取消加载，程序已终止。'); return; end
full_points_path = fullfile(points_filePath, points_fileName);
fprintf('正在加载数据自: %s\n', full_points_path);
load(full_points_path); % 加载 processedData 和 final_branches

%% --- 步骤 2: 提取电压并选择拟合模式 ---
V = extract_voltage_from_filename(points_fileName);
mode = questdlg('请选择物理模型:', '模型选择 (Mode Selection)', 'Electric Field', 'Doping', 'Electric Field');
if isempty(mode), disp('用户取消选择，程序已终止。'); return; end

% 初始化公共变量
config = [];
branch_mapping = [];      % 这是 Error Bar 计算所需的 "branch_labels"
objective_handle = [];
plot_func_handle = [];
hamiltonian_handle = [];  % V4.5 新增: 为 Error Bar 计算准备
fit_results_suffix = '';

switch mode
    case 'Electric Field'
        field_model_type = questdlg('请选择 Electric Field 的具体模型:', ...
            'Electric Field 模型选择', ...
            'Star-Coupling (简化版, 无A2s)', 'Mixed-Coupling (完整版, 无A2s)', 'Star-Coupling (简化版, 无A2s)');
        
        if isempty(field_model_type)
            disp('用户取消选择，程序已终止。'); return;
        end
        
        hamiltonian_handle = @hamiltonian_mos2_model; 
        
        switch field_model_type
            case 'Star-Coupling (简化版, 无A2s)'
                fprintf('\n--> 步骤 2: Electric Field (Star-Coupling) 模式 - 准备标记...\n');
                % (推荐您为您所有的 config 文件创建 '..._v_errorbar.m' 版本)
                % config = get_config_new_model_v_errorbar(); 
                config = get_config_new_model(); 
                config.model.type = 'Star';
                fit_results_suffix = '_field_star';
                
            case 'Mixed-Coupling (完整版, 无A2s)'
                fprintf('\n--> 步骤 2: Electric Field (Mixed-Coupling) 模式 - 准备标记...\n');
                config = get_config_mixed_model_v_errorbar();
                config.model.type = 'Mixed';
                fit_results_suffix = '_field_mixed';
        end
        
        branch_mapping = interactive_label_branches(processedData, final_branches, config, V);
        objective_handle = @(P) objective_function_new_model(P, final_branches, config, V, branch_mapping);
        plot_func_handle = @plot_results_new_model;
        
    case 'Doping'
        fprintf('\n--> 步骤 2: Doping 模式 - 选择激子数量...\n');
        fig_handle_ref = show_experimental_data_for_selection(processedData, final_branches);
        prompt = {'请参考弹出的 [实验数据参考] 图像, 输入要拟合的激子数量 (1-4):'};
        title = 'Doping 模型选择';
        definput = {'3'};
        answer = inputdlg(prompt, title, 1, definput);
        if ishandle(fig_handle_ref), close(fig_handle_ref); end
        if isempty(answer), disp('用户取消选择，程序已终止。'); return; end
        num_excitons = round(str2double(answer{1}));
        if isnan(num_excitons) || num_excitons < 1 || num_excitons > 4
            error('激子数量必须是 1 到 4 之间的整数。');
        end
        
        hamiltonian_handle = @hamiltonian_doping_model; 

        switch num_excitons
            case 1
                % config = get_config_doping_1X_v_errorbar(); 
                config = get_config_doping_1X(); 
            case 2
                % config = get_config_doping_2X_v_errorbar(); 
                config = get_config_doping_2X(); 
            case 3
                config = get_config_doping_3X_v_errorbar();
            case 4
                % config = get_config_doping_4X_v_errorbar(); 
                config = get_config_doping_4X(); 
        end
        
        config.model.type = 'Doping';
        fprintf('已加载 %d-激子 Doping 配置。\n', num_excitons);
        branch_mapping = interactive_label_branches_doping(processedData, final_branches, config);
        objective_handle = @(P) objective_function_doping_model(P, final_branches, config, branch_mapping);
        plot_func_handle = @plot_results_doping_model;
        fit_results_suffix = sprintf('_doping_%dX', num_excitons);
end

%% --- 步骤 3: 优化拟合 (通用流程) ---
fprintf('\n--> 步骤 3: 加载配置并开始执行优化拟合...\n');
[P_initial, lb, ub, num_params] = build_param_vectors(config);
fprintf('>>> 根据配置文件，动态构建了长度为 %d 的待优化参数向量。\n', num_params);

ga_options = optimoptions('ga', 'Display', 'iter', 'PopulationSize', config.optimizer.ga_pop_size, 'MaxGenerations', config.optimizer.ga_max_gen, 'InitialPopulationMatrix', P_initial', 'UseParallel', config.optimizer.use_parallel);
fprintf('\n--- G A 运行开始，正在运行遗传算法 (GA) 进行全局搜索... ---\n');
[P_ga, ~] = ga(objective_handle, num_params, [], [], [], [], lb, ub, [], ga_options);

fmin_options = optimoptions('fmincon', 'Display', 'iter', 'Algorithm', 'sqp', 'MaxFunctionEvaluations', config.optimizer.fmin_max_evals);
fprintf('\n--- G A 运行结束，正在运行 fmincon 进行局部精修... ---\n');
[P_final, fval_final] = fmincon(objective_handle, P_ga, [], [], [], [], lb, ub, [], fmin_options);
fprintf('\n--- 拟合完成。最终误差值 (fval): %e ---\n\n', fval_final);

% (此版本的 V4.5 Error Bar 计算块已被 V4.6 的独立脚本取代)
% (我们只进行拟合，不在此处计算 Error Bar)

%% --- 步骤 4: 结果可视化与保存 (V4.6 更新) ---
fprintf('\n--> 步骤 4: 结果可视化与保存...\n');
fit_results.P_final_vector = P_final;
fit_results.final_params_struct = unpack_params_new_model(P_final, config); 
fit_results.fval_final = fval_final;
fit_results.config = config;
fit_results.source_file = full_points_path;
fit_results.voltage = V;
fit_results.fit_mode = mode;

% --- *** V4.6 关键修复 *** ---
% 将用于拟合的能支映射关系保存下来
% 这是独立计算 Error Bar 的 *必要条件*
fit_results.branch_mapping = branch_mapping;
% --------------------------

if contains(fit_results_suffix, 'mixed')
    fit_results.field_model_type = 'Mixed-Coupling';
elseif contains(fit_results_suffix, 'star')
    fit_results.field_model_type = 'Star-Coupling';
end

plot_func_handle(processedData, final_branches, fit_results);

[~, name, ~] = fileparts(points_fileName);
final_save_filename_mat = fullfile(points_filePath, [name, fit_results_suffix, '_final_fit_results.mat']);
final_save_filename_png = fullfile(points_filePath, [name, fit_results_suffix, '_final_fit_figure.png']);

% V4.6: 保存时不包含空的 Error Bar 字段
save(final_save_filename_mat, 'fit_results');

if ishandle(gcf), saveas(gcf, final_save_filename_png); else, fprintf('警告: 绘图句柄无效, 未能自动保存图像。\n'); end
fprintf('已将最终拟合参数和图像保存到以下路径: \n');
fprintf('  MAT数据: %s\n', final_save_filename_mat);
fprintf('  图像文件: %s\n', final_save_filename_png);
fprintf('\n--- 所有处理已完成。 ---\n');

%% --- 辅助函数 (与 V4.5 相同) ---
function [P_vec, lb_vec, ub_vec, num_params] = build_param_vectors(config)
    params_def = config.model.params_definition;
    P_vec = []; lb_vec = []; ub_vec = [];
    for i = 1:length(params_def)
        p_def = params_def(i);
        len = p_def.length; 
        if isempty(len) || (isnumeric(len) && len == 0)
             continue; 
        end
        P_vec = [P_vec, p_def.initial_guess(1:len)];
        lb_vec = [lb_vec, p_def.lb(1:len)];
        ub_vec = [ub_vec, p_def.ub(1:len)];
    end
    P_vec = P_vec'; lb_vec = lb_vec'; ub_vec = ub_vec';
    num_params = length(P_vec);
end

function fig_handle = show_experimental_data_for_selection(processedData, final_branches)
    fig_handle = figure('Name', '实验数据参考', 'Position', [150, 150, 800, 600]);
    hold on; box on; grid on;
    pcolor(processedData.k_axis, processedData.E_axis, processedData.Intensity);
    shading flat; set(gca, 'YDir', 'normal'); colormap('hot'); colorbar;
    num_exp_branches = sum(~cellfun(@isempty, final_branches));
    if num_exp_branches > 0
        colors = lines(num_exp_branches);
        branch_counter = 1;
        for i = 1:length(final_branches)
            if ~isempty(final_branches{i})
                plot(final_branches{i}(:,1), final_branches{i}(:,2), 'o', ...
                    'Color', colors(branch_counter,:), ...
                    'MarkerFaceColor', colors(branch_counter,:), 'MarkerSize', 5, ...
                    'DisplayName', sprintf('实验分支 %d', i));
                branch_counter = branch_counter + 1;
            end
        end
        legend('show', 'Location', 'best');
    end
    title('请参考此图, 判断激子模式数量');
    xlabel('波矢 k');
    ylabel('能量 E [eV]');
    hold off;
    axis tight;
    drawnow;
end

% (V4.6 不再需要 merge_structs，因为它不再计算 Error Bar)
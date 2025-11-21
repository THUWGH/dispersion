% =========================================================================
%                         模型拟合 - 主控脚本 (MoS2版 V4.4)
%
%   V4.4 更新 (基于 V4.3):
%   - 错误修复: 修正了 "此类型的变量不支持使用点进行索引" 的错误。
%   - 原因: 函数句柄 (objective_handle) 定义的时机过早，捕获了空的
%     config 变量。
%   - 解决方案: 将 objective_handle 和 plot_func_handle 的定义
%     移动到 switch 语句块内部，确保它们在 config 被完全赋值后才被创建。
%   - (此版本为完整版，包含了所有必要的辅助函数定义)
% =========================================================================
clear; close all; clc;

fprintf('--- 欢迎使用MoS2激子-极化激元模型拟合程序 (V4.4) ---\n\n');

%% --- 步骤 1: 加载已提取的数据点文件 ---
fprintf('--> 步骤 1: 请选择您之前保存的 `_extracted_points.mat` 文件...\n');
[points_fileName, points_filePath] = uigetfile('*.mat', '请选择已提取的数据点文件');
if isequal(points_fileName, 0), disp('用户取消加载，程序已终止。'); return; end
full_points_path = fullfile(points_filePath, points_fileName);
fprintf('正在加载数据自: %s\n', full_points_path);
load(full_points_path);

%% --- 步骤 2: 提取电压并选择拟合模式 ---
V = extract_voltage_from_filename(points_fileName);
mode = questdlg('请选择物理模型:', '模型选择 (Mode Selection)', 'Electric Field', 'Doping', 'Electric Field');
if isempty(mode), disp('用户取消选择，程序已终止。'); return; end

% 初始化公共变量
config = [];
branch_mapping = [];
objective_handle = [];
plot_func_handle = [];
fit_results_suffix = '';

switch mode
    case 'Electric Field'
        field_model_type = questdlg('请选择 Electric Field 的具体模型:', ...
            'Electric Field 模型选择', ...
            'Star-Coupling (简化版, 无A2s)', 'Mixed-Coupling (完整版, 无A2s)', 'Star-Coupling (简化版, 无A2s)');
        
        if isempty(field_model_type)
            disp('用户取消选择，程序已终止。'); return;
        end
        
        switch field_model_type
            case 'Star-Coupling (简化版, 无A2s)'
                fprintf('\n--> 步骤 2: Electric Field (Star-Coupling) 模式 - 准备标记...\n');
                config = get_config_new_model();
                config.model.type = 'Star';
                fit_results_suffix = '_field_star';
                
            case 'Mixed-Coupling (完整版, 无A2s)'
                fprintf('\n--> 步骤 2: Electric Field (Mixed-Coupling) 模式 - 准备标记...\n');
                config = get_config_mixed_model();
                config.model.type = 'Mixed';
                fit_results_suffix = '_field_mixed';
        end
        
        % 统一调用标记函数
        branch_mapping = interactive_label_branches(processedData, final_branches, config, V);
        
        % --- V4.4 修正: 在 config 和 branch_mapping 赋值后定义句柄 ---
        objective_handle = @(P) objective_function_new_model(P, final_branches, config, V, branch_mapping);
        plot_func_handle = @plot_results_new_model;
        
    case 'Doping'
        % (此部分无任何改动，完全保留原有功能)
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
        switch num_excitons
            case 1, config = get_config_doping_1X();
            case 2, config = get_config_doping_2X();
            case 3, config = get_config_doping_3X();
            case 4, config = get_config_doping_4X();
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

%% --- 步骤 4: 结果可视化与保存 (通用流程) ---
fprintf('--> 步骤 4: 结果可视化与保存...\n');
fit_results.P_final_vector = P_final;
fit_results.final_params_struct = unpack_params_new_model(P_final, config); 
fit_results.fval_final = fval_final;
fit_results.config = config;
fit_results.source_file = full_points_path;
fit_results.voltage = V;
fit_results.fit_mode = mode;
if contains(fit_results_suffix, 'mixed')
    fit_results.field_model_type = 'Mixed-Coupling';
elseif contains(fit_results_suffix, 'star')
    fit_results.field_model_type = 'Star-Coupling';
end
plot_func_handle(processedData, final_branches, fit_results);
[~, name, ~] = fileparts(points_fileName);
final_save_filename_mat = fullfile(points_filePath, [name, fit_results_suffix, '_final_fit_results.mat']);
final_save_filename_png = fullfile(points_filePath, [name, fit_results_suffix, '_final_fit_figure.png']);
save(final_save_filename_mat, 'fit_results');
if ishandle(gcf), saveas(gcf, final_save_filename_png); else, fprintf('警告: 绘图句柄无效, 未能自动保存图像。\n'); end
fprintf('已将最终拟合参数和图像保存到以下路径: \n');
fprintf('  MAT数据: %s\n', final_save_filename_mat);
fprintf('  图像文件: %s\n', final_save_filename_png);
fprintf('\n--- 所有处理已完成。 ---\n');

%% --- 辅助函数 (V4.4 完整版, 修正遗漏问题) ---
function [P_vec, lb_vec, ub_vec, num_params] = build_param_vectors(config)
    % 此函数是通用的，它完全由 config.model.params_definition 驱动
    params_def = config.model.params_definition;
    P_vec = []; lb_vec = []; ub_vec = [];
    for i = 1:length(params_def)
        p_def = params_def(i);
        len = p_def.length; 
        P_vec = [P_vec, p_def.initial_guess(1:len)];
        lb_vec = [lb_vec, p_def.lb(1:len)];
        ub_vec = [ub_vec, p_def.ub(1:len)];
    end
    P_vec = P_vec'; lb_vec = lb_vec'; ub_vec = ub_vec';
    num_params = length(P_vec);
end

function fig_handle = show_experimental_data_for_selection(processedData, final_branches)
    % 创建一个新图窗来显示数据
    fig_handle = figure('Name', '实验数据参考', 'Position', [150, 150, 800, 600]);
    hold on; box on; grid on;

    % 绘制背景色图
    pcolor(processedData.k_axis, processedData.E_axis, processedData.Intensity);
    shading flat; set(gca, 'YDir', 'normal'); colormap('hot'); colorbar;

    % 绘制提取的实验数据点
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
    drawnow; % 确保图像立即显示
end
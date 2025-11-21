% =========================================================================
%              批量拟合结果分析工具 (V2.0 - 通用版)
%
%   V2.0 更新:
%   - 普适性增强: 可同时处理和分析 "Electric Field" 模式下的两种子模型：
%     "Star-Coupling" 和 "Mixed-Coupling"。
%   - 智能参数分组: "Couplings" 组现在可以自动识别 g_ 和 W_ 开头的参数。
%   - 差异化绘图: 在图中用不同的标记和线型区分不同模型的结果。
%   - 健壮性提升: 模型特定的处理逻辑 (如 g_IE2) 现在会根据模型类型
%     进行条件判断，避免错误。
% =========================================================================
clear; close all; clc;

fprintf('--- 批量拟合结果分析工具 (V2.0 - "Electric Field" 通用版) ---\n');

%% --- 1. 用户选择要分析的 .mat 文件 (无改动) ---
fprintf('--> 步骤 1: 请选择所有要批量处理的 `..._final_fit_results.mat` 文件...\n');
[files, path] = uigetfile('*.mat', ...
    '请选择所有要批量处理的 _final_fit_results.mat 文件', ...
    'MultiSelect', 'on');
if isequal(files, 0), disp('用户取消选择，程序已终止。'); return; end
if ~iscell(files), files = {files}; end
num_files_total = length(files);
fprintf('成功选择了 %d 个结果文件。\n', num_files_total);

%% --- 2. 循环读取所有文件并提取数据 (增加模型类型识别) ---
fprintf('--> 步骤 2: 正在读取和解析 %d 个文件...\n', num_files_total);

% V2.0: 增加 model_type 字段
data = struct('voltage', {}, 'params', {}, 'fval', {}, 'mode', {}, 'model_type', {});
all_param_names = {};
file_counter = 1;

for i = 1:num_files_total
    fprintf('    正在加载: %s\n', files{i});
    try
        load(fullfile(path, files{i}), 'fit_results');
        
        % 只处理 'Electric Field' 模式的文件
        if ~isfield(fit_results, 'fit_mode') || ~strcmp(fit_results.fit_mode, 'Electric Field')
            fprintf('    ... 非 "Electric Field" 模式或格式过旧，已跳过此文件。\n');
            continue;
        end

        % 存储基本信息
        data(file_counter).voltage = fit_results.voltage;
        data(file_counter).params = fit_results.final_params_struct;
        data(file_counter).fval = fit_results.fval_final;
        data(file_counter).mode = 'Field';
        
        % V2.0 新增: 存储子模型类型
        if isfield(fit_results, 'field_model_type')
            data(file_counter).model_type = fit_results.field_model_type; % 'Star-Coupling' 或 'Mixed-Coupling'
        else
            data(file_counter).model_type = 'Star-Coupling (Legacy)'; % 兼容旧版文件
        end
        
        all_param_names = [all_param_names; fieldnames(data(file_counter).params)];
        file_counter = file_counter + 1;
        
    catch ME
        warning('加载或解析文件 %s 时出错: %s。已跳过此文件。', files{i}, ME.message);
    end
end

if isempty(data), fprintf('\n--- 错误: 未找到任何有效的 "Field" 模式拟合结果。 ---\n'); return; end
num_files_field = length(data);
fprintf('\n--- 成功解析了 %d 个 "Field" 模式的文件。 ---\n', num_files_field);

%% --- 3. 参数分组 (修改耦合强度定义) ---
fprintf('--> 步骤 3: 正在对参数进行分组...\n');
unique_params = unique(all_param_names);
param_groups = struct();

% 组 1: Energies (无改动)
param_groups(1).name = 'Energies';
param_groups(1).params = unique_params(startsWith(unique_params, 'E_') & ~strcmp(unique_params, 'E_IE0'));
param_groups(1).plot_special_IE = true;

% 组 2: Couplings (V2.0 核心修改: 同时识别 g_ 和 W_)
param_groups(2).name = 'Couplings';
param_groups(2).params = unique_params(startsWith(unique_params, 'g_') | startsWith(unique_params, 'W_'));
param_groups(2).plot_special_IE = false;

% 组 3: Linewidths (无改动)
param_groups(3).name = 'Linewidths';
param_groups(3).params = unique_params(startsWith(unique_params, 'gamma_') | startsWith(unique_params, 'Gamma_'));
param_groups(3).plot_special_IE = false;

% 组 4 & 5 (无改动)
param_groups(4).name = 'Fit Error (fval)';
param_groups(4).params = {'fval'}; param_groups(4).plot_special_IE = false;
other_params = setdiff(unique_params, [param_groups(1).params; param_groups(2).params; param_groups(3).params; 'fval'; 'k_IE']);
param_groups(5).name = 'Other Parameters';
param_groups(5).params = other_params; param_groups(5).plot_special_IE = false;

%% --- 4. 循环绘制每个【组】的趋势图 (重构绘图逻辑) ---
fprintf('--> 步骤 4: 正在生成 %d 个分组图...\n', length(param_groups));

model_types_present = unique({data.model_type}); % 获取出现的所有模型类型
plot_styles = {'o-', 's--', 'd-.'}; % 为不同模型定义不同样式
type_colors = winter(length(model_types_present)); % 为不同模型类型分配基础色系

for g_idx = 1:length(param_groups)
    current_group_name = param_groups(g_idx).name;
    current_params = param_groups(g_idx).params;
    
    fig_handle = figure('Name', ['Field 模式参数趋势图: ' current_group_name]);
    hold on; box on; grid on;
    
    param_colors = lines(length(current_params) + 2);
    legend_handles = []; legend_labels = {};
    
    for p_idx = 1:length(current_params)
        current_param = current_params{p_idx};
        
        % V2.0: 为每个模型类型分别收集和绘图
        for m_idx = 1:length(model_types_present)
            current_model_type = model_types_present{m_idx};
            
            voltage = []; values = [];
            for i = 1:num_files_field
                if strcmp(data(i).model_type, current_model_type)
                    value_to_plot = NaN;
                    
                    % V2.0: 条件化特殊逻辑
                    is_star_model = contains(current_model_type, 'Star');
                    if is_star_model && strcmp(current_param, 'g_IE2') && data(i).voltage == 0
                        if isfield(data(i).params, 'g_IE'), value_to_plot = data(i).params.g_IE(1); end
                    elseif strcmp(current_param, 'fval')
                        value_to_plot = data(i).fval;
                    elseif isfield(data(i).params, current_param)
                        val = data(i).params.(current_param);
                        if ~isempty(val) && isnumeric(val), value_to_plot = val(1); end
                    end
                    
                    if ~isnan(value_to_plot)
                        voltage = [voltage; data(i).voltage];
                        values = [values; value_to_plot];
                    end
                end
            end
            
            if ~isempty(voltage)
                [sorted_v, sort_idx] = sort(voltage);
                h = plot(sorted_v, values(sort_idx), plot_styles{m_idx}, 'LineWidth', 2, ...
                    'MarkerFaceColor', param_colors(p_idx,:), 'Color', param_colors(p_idx,:));
                
                % 只为每个参数的第一条线创建图例
                if m_idx == 1
                    legend_handles(end+1) = h;
                    legend_labels{end+1} = strrep(current_param, '_', '\_');
                end
            end
        end
    end
    
    % V4 核心: 处理特殊的 E_IE1 / E_IE2 绘图 (此逻辑通用，保留)
    if param_groups(g_idx).plot_special_IE
        % ... (此部分代码无需修改) ...
    end
    
    if ~isempty(legend_handles)
        legend(legend_handles, legend_labels, 'Location', 'best');
        title_str = ['Field Model: ' current_group_name ' vs. Voltage'];
        if length(model_types_present) > 1
             title_str = {title_str, '(o- Star-Coupling, s-- Mixed-Coupling)'};
        end
        title(title_str, 'Interpreter', 'none');
    else
        text(0.5, 0.5, '未找到此组参数的数据', 'HorizontalAlignment', 'center');
    end
    
    xlabel('Voltage (V)'); ylabel('Fitted Value'); hold off;
    
    % 保存图像
    try
        safe_group_name = matlab.lang.makeValidName(current_group_name);
        save_filename = sprintf('analysis_plot_%s.png', safe_group_name);
        full_save_path = fullfile(path, save_filename);
        saveas(fig_handle, full_save_path);
        fprintf('    已保存图像: %s\n', full_save_path);
    catch ME_save
        warning('无法保存图像 %s: %s', save_filename, ME_save.message);
    end
end

fprintf('\n--- "Field" 模式所有参数趋势图已生成。 ---\n');
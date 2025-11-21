function plot_results_doping_model(processedData, final_branches, fit_results)
% =========================================================================
%                       plot_results_doping_model.m (V7)
%                  ("Doping" 模式 - 完整功能绘图脚本)
%
%   - V7 路径修复:
%     - 修复了 "函数或变量 'points_filePath' 无法识别" 的低级错误。
%     - 脚本现在从传入的 'fit_results.source_file' 变量中正确提取文件路径 'filePath'。
% =========================================================================

%% --- 1. 解包数据与参数 ---
config = fit_results.config;
V = fit_results.voltage; 
fitted_params_free = fit_results.final_params_struct;
params_fixed = config.model.fixed_params;
num_exp_branches = sum(~cellfun(@isempty, final_branches));
k_smooth = linspace(min(processedData.k_axis), max(processedData.k_axis), 401);

% 从Config获取激子定义
num_excitons = config.model.num_excitons;
exciton_list = config.model.exciton_list;
exciton_names_plot = config.model.exciton_names_plot;

%% --- 2. 参数打印 ---
fprintf('\n================== Final Fit Results (Doping Model, V = %.2f V) ==================\n', V);
fprintf('Source File: %s\n', fit_results.source_file);
fprintf('Fitted with %d exciton(s): %s\n', num_excitons, strjoin(exciton_list, ', '));
fprintf('Final Error (fval): %e\n\n', fit_results.fval_final);
fprintf('--- Fitted Free Parameters ---\n');
param_names = fieldnames(fitted_params_free);
param_values = struct2cell(fitted_params_free);
results_table = table(param_values, 'RowNames', param_names);
disp(results_table);
fprintf('==================================================================\n');

%% --- 3. 计算所有理论曲线 ---
% a. 裸模 (Bare Modes)
E_C_bare = fitted_params_free.E_cav_0 + fitted_params_free.m_eff * (k_smooth - fitted_params_free.k_shift).^2;

bare_exciton_energies = NaN(num_excitons, 1);
for i = 1:num_excitons
    ex_name = exciton_list{i}; E_name = ['E_' ex_name]; val_found = false;
    if isfield(fitted_params_free, E_name), val = fitted_params_free.(E_name); if ~isempty(val), bare_exciton_energies(i) = val(1); val_found = true; end, end
    if ~val_found && isfield(params_fixed, E_name), val = params_fixed.(E_name); if ~isempty(val), bare_exciton_energies(i) = val(1); val_found = true; end, end
    if ~val_found, error('绘图错误: 找不到激子 "%s" 的有效能量值 (E_%s)', ex_name, ex_name); end
end

% b. 最终耦合极化激元曲线
[E_final, ~] = hamiltonian_doping_model(fit_results.P_final_vector, k_smooth, config);

% c. Hopfield系数
Hopfield_final = calculate_hopfield_coeffs_doping(fit_results.P_final_vector, k_smooth, config);


%% --- 4. 准备文件名用于保存 ---
% --- V7 修正: 从 fit_results.source_file 提取 'filePath' ---
[filePath, baseName, ~] = fileparts(fit_results.source_file);
% --- 修正结束 ---

baseName = strrep(baseName, '_extracted_points', '');
fit_results_suffix = fit_results.fit_mode; 
if ~strcmp(fit_results_suffix, '_field')
    fit_results_suffix = sprintf('_doping_%dX', num_excitons);
end

% --- V7 修正: 使用 'filePath' 变量 ---
save_path_full = fullfile(filePath, [baseName, fit_results_suffix, '_fit_full_dispersion.png']);
save_path_hybrid = fullfile(filePath, [baseName, fit_results_suffix, '_fit_hybrid_dispersion.png']);
save_path_hopfield = fullfile(filePath, [baseName, fit_results_suffix, '_fit_hopfield_coeffs.png']);
% --- 修正结束 ---


%% --- 5. 绘图区域 ---

% =========================================================================
%                       图 1: 完整色散拟合图
% =========================================================================
fig1 = figure('Name', sprintf('[Doping Fit - Full] %s', fit_results.source_file), ...
       'Position', [100, 100, 900, 700]);
hold on; box on; grid on;

% 绘制背景色图
pcolor(processedData.k_axis, processedData.E_axis, processedData.Intensity);
shading flat; set(gca, 'YDir', 'normal'); colormap('parula'); colorbar;

% 绘制提取的实验数据点
colors = lines(num_exp_branches);
for i = 1:length(final_branches)
    if ~isempty(final_branches{i})
        scatter(final_branches{i}(:,1), final_branches{i}(:,2), 25, colors(i,:), ...
                'filled', 'HandleVisibility', 'off', 'MarkerEdgeColor', 'k', 'LineWidth', 0.5);
    end
end

% 绘制裸模
plot(k_smooth, E_C_bare, 'b--', 'LineWidth', 2, 'DisplayName', 'Bare Photon');

exciton_colors = {'r', 'm', 'c', [1 0.5 0]};
exciton_linestyle = '--';
for i = 1:num_excitons
    color_idx = mod(i-1, length(exciton_colors)) + 1;
    plot(k_smooth, ones(size(k_smooth)) * bare_exciton_energies(i), ...
         'Color', exciton_colors{color_idx}, 'LineStyle', exciton_linestyle, ...
         'LineWidth', 2, 'DisplayName', exciton_names_plot{i});
end

% 绘制最终拟合的极化激元曲线
num_polariton_branches = size(E_final, 1);
for i = 1:num_polariton_branches
    plot(k_smooth, E_final(i,:), 'g', 'LineWidth', 3, 'DisplayName', sprintf('Polariton %d', i));
end

hold off;
title(sprintf('Doping Model: Full Dispersion Fit (%d Excitons, V=%.2f V)\nFinal Error = %.4e', ...
      num_excitons, V, fit_results.fval_final), 'Interpreter', 'none');
xlabel('Wave Vector k');
ylabel('Energy E [eV]');
legend('show', 'Location', 'best');
axis tight;
ylim_vals = ylim; % 获取Y轴范围用于其他图
saveas(fig1, save_path_full);
fprintf('Saved full dispersion plot: %s\n', save_path_full);


% =========================================================================
%                       图 2: 混合视图
% =========================================================================
fig2 = figure('Name', sprintf('[Doping Fit - Hybrid] %s', fit_results.source_file), ...
       'Position', [200, 200, 900, 700]);
hold on; box on; grid on;

% 绘制完整的背景色图
pcolor(processedData.k_axis, processedData.E_axis, processedData.Intensity);
shading flat; set(gca, 'YDir', 'normal'); colormap('parula'); colorbar;

% 定义分割点和数据掩码
k_split = fitted_params_free.k_shift;
mask = k_smooth >= k_split; % 只绘制 k >= k_shift 的部分

% 创建用于绘图的掩码后数据
k_plot = k_smooth; k_plot(~mask) = NaN;
E_C_plot = E_C_bare; E_C_plot(~mask) = NaN;
E_final_plot = E_final; E_final_plot(:, ~mask) = NaN;

% 只在右半侧绘制裸模和拟合曲线 (移除 DisplayName)
plot(k_plot, E_C_plot, 'b--', 'LineWidth', 2, 'HandleVisibility', 'off');

for i = 1:num_excitons
    color_idx = mod(i-1, length(exciton_colors)) + 1;
    E_X_plot = ones(size(k_smooth)) * bare_exciton_energies(i);
    E_X_plot(~mask) = NaN;
    plot(k_plot, E_X_plot, 'Color', exciton_colors{color_idx}, ...
        'LineStyle', exciton_linestyle, 'LineWidth', 2, 'HandleVisibility', 'off');
end

for i = 1:num_polariton_branches
    plot(k_plot, E_final_plot(i,:), 'g', 'LineWidth', 3, 'HandleVisibility', 'off');
end

% 添加一条垂直分割线
plot([k_split k_split], ylim_vals, 'w:', 'LineWidth', 2, 'HandleVisibility', 'off');

hold off;
title(sprintf('Doping Model: Hybrid View (V = %.2f V)', V), 'Interpreter', 'none');
xlabel('Wave Vector k');
ylabel('Energy E [eV]');
axis tight;
ylim(ylim_vals); % 统一Y轴范围
saveas(fig2, save_path_hybrid);
fprintf('Saved hybrid dispersion plot: %s\n', save_path_hybrid);


% =========================================================================
%                       图 3: Hopfield 系数图
% =========================================================================
fig3 = figure('Name', sprintf('[Doping Fit - Hopfield] %s', fit_results.source_file), ...
       'Position', [400, 400, 1200, 800]);

% 动态生成组分标签
component_labels = [{'Photon'}, exciton_list];

num_components = length(component_labels);

% 动态设定子图布局
if num_polariton_branches <= 4, nrows = 2; ncols = 2;
elseif num_polariton_branches <= 6, nrows = 2; ncols = 3;
else, nrows = 3; ncols = 3;
end

% 循环绘制每个极化激元分支的Hopfield系数
for i = 1:num_polariton_branches
    subplot(nrows, ncols, i);
    hold on; box on; grid on;
    
    % 绘制该分支的每个组分
    for j = 1:num_components
        plot(k_smooth, squeeze(Hopfield_final(j, i, :)), 'LineWidth', 2, 'DisplayName', component_labels{j});
    end
    
    hold off;
    title(sprintf('Polariton Branch %d', i));
    xlabel('Wave Vector k');
    ylabel('Hopfield Coefficient');
    ylim([0, 1.05]);
    legend('show', 'Location', 'best');
end

% 添加总标题
sgtitle(sprintf('Doping Model: Hopfield Coefficients (V=%.2f V)', V), 'FontSize', 16, 'FontWeight', 'bold');

saveas(fig3, save_path_hopfield);
fprintf('Saved Hopfield coefficient plot: %s\n', save_path_hopfield);

end


%% --- 本地辅助函数 ---

function Hopfield = calculate_hopfield_coeffs_doping(P, k, config)
% =========================================================================
%                本地辅助函数: calculate_hopfield_coeffs_doping
%   - 功能: 专门用于计算 Doping 模型的 Hopfield 系数。
%   - 逻辑: 重新构建哈密顿量矩阵并求解其本征矢量。
% =========================================================================

% --- 1. 解包参数 ---
params_free = unpack_params_new_model(P, config);
params_fixed = config.model.fixed_params;
num_excitons = config.model.num_excitons;
total_dim = num_excitons + 1;
num_k_points = length(k);

Hopfield_full = zeros(total_dim, total_dim, num_k_points);

% --- 2. 循环计算每个k点的哈密顿量并求解 ---
for i = 1:num_k_points
    % 使用与 hamiltonian_doping_model(V3) 完全相同的逻辑来构建 H 矩阵
    k_val = k(i);
    H = zeros(total_dim, total_dim);
    E_C_k = params_free.E_cav_0 + params_free.m_eff * (k_val - params_free.k_shift)^2;
    H(1,1) = E_C_k - 1i * params_free.gamma_cav / 2;
    
    for ex_idx = 1:num_excitons
        matrix_idx = ex_idx + 1;
        ex_name = config.model.exciton_list{ex_idx};
        E_name = ['E_' ex_name]; G_name = ['Gamma_' ex_name]; g_name = ['g_' ex_name];
        
        E_val = []; G_val = []; g_val = []; val_found = false;

        val_found = false;
        if isfield(params_free, E_name), val = params_free.(E_name); if ~isempty(val), E_val = val; val_found = true; end, end
        if ~val_found && isfield(params_fixed, E_name), val = params_fixed.(E_C_name); if ~isempty(val), E_val = val; val_found = true; end, end
        if ~val_found, error('Hopfield计算错误: 找不到激子 "%s" 的有效能量 (E_%s)', ex_name, ex_name); end

        val_found = false;
        if isfield(params_free, G_name), val = params_free.(G_name); if ~isempty(val), G_val = val; val_found = true; end, end
        if ~val_found && isfield(params_fixed, G_name), val = params_fixed.(G_name); if ~isempty(val), G_val = val; val_found = true; end, end
        if ~val_found, error('Hopfield计算错误: 找不到激子 "%s" 的有效线宽 (Gamma_%s)', ex_name, ex_name); end

        val_found = false;
        if isfield(params_free, g_name), val = params_free.(g_name); if ~isempty(val), g_val = val; val_found = true; end, end
        if ~val_found && isfield(params_fixed, g_name), val = params_fixed.(g_name); if ~isempty(val), g_val = val; val_found = true; end, end
        if ~val_found, error('Hopfield计算错误: 找不到激子 "%s" 的有效耦合强度 (g_%s)', ex_name, ex_name); end
        
        H(matrix_idx, matrix_idx) = E_val(1) - 1i * G_val(1) / 2;
        H(1, matrix_idx) = g_val(1);
        H(matrix_idx, 1) = g_val(1);
    end
    
    % --- 3. 对角化，排序，并计算Hopfield系数 ---
    [V_eig, D_eig] = eig(H);
    [~, sort_idx] = sort(real(diag(D_eig)));
    V_sorted = V_eig(:, sort_idx);
    Hopfield_full(:, :, i) = abs(V_sorted).^2;
end
Hopfield = Hopfield_full;
end


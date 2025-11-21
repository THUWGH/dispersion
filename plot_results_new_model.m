function plot_results_new_model(processedData, final_branches, fit_results)
% =========================================================================
%                       plot_results_new_model.m (V4.5 - Final)
%   - 最终修正版:
%     1. 恢复了被错误省略的 "图 2: 混合视图色散图" 的完整绘图代码。
%     2. 根据用户要求，禁用了 "图 3: 独立线宽色散图" 的生成。
%     3. 确保所有绘图逻辑都能正确处理 'Star' 和 'Mixed' 两种模型。
%     4. 保证此文件是功能完整的、可直接替换的最终版本。
% =========================================================================

%% --- 1. 解包数据与参数 ---
config = fit_results.config;
V = fit_results.voltage;
fitted_params_free = fit_results.final_params_struct;
params_fixed = config.model.fixed_params;
model_type = config.model.type;
num_exp_branches = sum(~cellfun(@isempty, final_branches));
k_smooth = linspace(min(processedData.k_axis), max(processedData.k_axis), 401);

fprintf('\n--- Generating plots for [%s] model ---\n', model_type);

%% --- 2. 参数打印 ---
fprintf('\n================== Final Fit Results (V = %.2f V) ==================\n', V);
fprintf('Source File: %s\n', fit_results.source_file);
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
E_X_bare_A1s = ones(size(k_smooth)) * params_fixed.E_A1s;
E_X_bare_B   = ones(size(k_smooth)) * fitted_params_free.E_B;
E_X_bare_IE1 = ones(size(k_smooth)) * (fitted_params_free.E_IE0 + fitted_params_free.k_IE * V);
E_X_bare_IE2 = ones(size(k_smooth)) * (fitted_params_free.E_IE0 - fitted_params_free.k_IE * V);

% b. 最终耦合极化激元曲线 (能量和线宽)
if strcmp(model_type, 'Star')
    [E_final, Gamma_final] = hamiltonian_mos2_model(fit_results.P_final_vector, k_smooth, config, V);
elseif strcmp(model_type, 'Mixed')
    [E_final, Gamma_final] = hamiltonian_mixed_model(fit_results.P_final_vector, k_smooth, config, V);
else
    error('Unknown model type in plot_results: %s', model_type);
end

% c. 计算Hopfield系数
Hopfield_final = calculate_hopfield_coeffs(fit_results.P_final_vector, k_smooth, config, V);

%% --- 4. 准备文件名用于保存 ---
[filePath, baseName, ~] = fileparts(fit_results.source_file);
baseName = strrep(baseName, '_extracted_points', '');
save_path_full = fullfile(filePath, [baseName, '_fit_full_dispersion.png']);
save_path_hybrid = fullfile(filePath, [baseName, '_fit_hybrid_dispersion.png']);
% save_path_linewidth = fullfile(filePath, [baseName, '_fit_linewidth.png']); % 线宽图已禁用
save_path_hopfield = fullfile(filePath, [baseName, '_fit_hopfield_coeffs.png']);

%% --- 5. 绘图区域 ---

% =========================================================================
%                       图 1: 完整色散拟合图
% =========================================================================
fig1 = figure('Name', sprintf('[Full Plot] %s', fit_results.source_file), ...
       'Position', [100, 100, 900, 700]);
hold on; box on; grid on;

pcolor(processedData.k_axis, processedData.E_axis, processedData.Intensity);
shading flat; set(gca, 'YDir', 'normal'); colormap('parula'); colorbar;

colors = lines(num_exp_branches);
for i = 1:length(final_branches)
    if ~isempty(final_branches{i})
        scatter(final_branches{i}(:,1), final_branches{i}(:,2), 25, colors(i,:), ...
                'filled', 'HandleVisibility', 'off', 'MarkerEdgeColor', 'k', 'LineWidth', 0.5);
    end
end

plot(k_smooth, E_C_bare, 'b--', 'LineWidth', 2, 'DisplayName', 'Bare Photon');
plot(k_smooth, E_X_bare_A1s, 'r--', 'LineWidth', 2, 'DisplayName', 'Bare Exciton A1s');
plot(k_smooth, E_X_bare_B, 'm--', 'LineWidth', 2, 'DisplayName', 'Bare Exciton B');
if V == 0
    plot(k_smooth, E_X_bare_IE1, '--', 'Color', [1 0.5 0], 'LineWidth', 2, 'DisplayName', 'Bare Exciton IE (degen.)');
else
    plot(k_smooth, E_X_bare_IE1, '--', 'Color', [1 0.5 0], 'LineWidth', 2, 'DisplayName', 'Bare Exciton IE1');
    plot(k_smooth, E_X_bare_IE2, '--', 'Color', [1 0.5 0], 'LineWidth', 2, 'HandleVisibility', 'off');
end

num_polariton_branches = size(E_final, 1);
for i = 1:num_polariton_branches
    plot(k_smooth, E_final(i,:), 'g', 'LineWidth', 3, 'DisplayName', sprintf('Polariton %d', i));
end

hold off;
title(sprintf('Full Dispersion Fit (%s Model, V=%.2f V)\nFinal Error = %.4e', model_type, V, fit_results.fval_final), 'Interpreter', 'none');
xlabel('Wave Vector k');
ylabel('Energy E [eV]');
legend('show', 'Location', 'best');
axis tight;
ylim_vals = ylim;
saveas(fig1, save_path_full);
fprintf('Saved full dispersion plot: %s\n', save_path_full);


% =========================================================================
%               V4.5 恢复: 混合视图色散图 (图 2)
% =========================================================================
fig2 = figure('Name', sprintf('[Hybrid Plot] %s', fit_results.source_file), ...
       'Position', [200, 200, 900, 700]);
hold on; box on; grid on;

pcolor(processedData.k_axis, processedData.E_axis, processedData.Intensity);
shading flat; set(gca, 'YDir', 'normal'); colormap('parula'); colorbar;

k_split = fitted_params_free.k_shift;
mask = k_smooth >= k_split;
k_plot = k_smooth; k_plot(~mask) = NaN;
E_final_plot = E_final; E_final_plot(:, ~mask) = NaN;
E_C_plot = E_C_bare; E_C_plot(~mask) = NaN;
E_A1s_plot = E_X_bare_A1s; E_A1s_plot(~mask) = NaN;
E_B_plot = E_X_bare_B; E_B_plot(~mask) = NaN;
E_IE1_plot = E_X_bare_IE1; E_IE1_plot(~mask) = NaN;
E_IE2_plot = E_X_bare_IE2; E_IE2_plot(~mask) = NaN;

plot(k_plot, E_C_plot, 'b--', 'LineWidth', 2, 'HandleVisibility', 'off');
plot(k_plot, E_A1s_plot, 'r--', 'LineWidth', 2, 'HandleVisibility', 'off');
plot(k_plot, E_B_plot, 'm--', 'LineWidth', 2, 'HandleVisibility', 'off');
if V == 0
    plot(k_plot, E_IE1_plot, '--', 'Color', [1 0.5 0], 'LineWidth', 2, 'HandleVisibility', 'off');
else
    plot(k_plot, E_IE1_plot, '--', 'Color', [1 0.5 0], 'LineWidth', 2, 'HandleVisibility', 'off');
    plot(k_plot, E_IE2_plot, '--', 'Color', [1 0.5 0], 'LineWidth', 2, 'HandleVisibility', 'off');
end

for i = 1:num_polariton_branches
    plot(k_plot, E_final_plot(i,:), 'g', 'LineWidth', 3, 'HandleVisibility', 'off');
end

plot([k_split k_split], ylim_vals, 'w:', 'LineWidth', 2, 'HandleVisibility', 'off');

hold off;
title(sprintf('Hybrid View (V = %.2f V)', V), 'Interpreter', 'none');
xlabel('Wave Vector k');
ylabel('Energy E [eV]');
axis tight;
ylim(ylim_vals);
saveas(fig2, save_path_hybrid);
fprintf('Saved hybrid dispersion plot: %s\n', save_path_hybrid);


% =========================================================================
%               V4.5 禁用: 独立线宽色散图 (图 3)
% =========================================================================
% fprintf('Linewidth plot is disabled as per user request.\n');
% (此处原有的线宽图代码已移除)


% =========================================================================
%                       图 4: Hopfield 系数图
% =========================================================================
fig4 = figure('Name', sprintf('[Hopfield Coeffs] %s', fit_results.source_file), ...
       'Position', [400, 400, 1200, 800]);

if V == 0
    component_labels = {'Photon', 'A1s', 'IE (degen.)', 'B'};
else
    component_labels = {'Photon', 'A1s', 'IE1', 'IE2', 'B'};
end
num_components = length(component_labels);

if num_polariton_branches <= 4, nrows = 2; ncols = 2;
elseif num_polariton_branches <= 6, nrows = 2; ncols = 3;
else, nrows = 3; ncols = 3; end

for i = 1:num_polariton_branches
    subplot(nrows, ncols, i);
    hold on; box on; grid on;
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

sgtitle(sprintf('Hopfield Coefficient Distribution (%s Model, V=%.2f V)', model_type, V), 'FontSize', 16, 'FontWeight', 'bold');
saveas(fig4, save_path_hopfield);
fprintf('Saved Hopfield coefficient plot: %s\n', save_path_hopfield);

end


%% --- 本地辅助函数 (完整版) ---

function Hopfield = calculate_hopfield_coeffs(P, k, config, V)
% =========================================================================
%   本地辅助函数: calculate_hopfield_coeffs (V4.5)
%   - 功能: 根据 config.model.type 调用正确的逻辑来计算Hopfield系数。
% =========================================================================

params_free = unpack_params_new_model(P, config);
params_fixed = config.model.fixed_params;
model_type = config.model.type;
num_k_points = length(k);

if strcmp(model_type, 'Star')
    if V == 0, total_dim = 4; else, total_dim = 5; end
    Hopfield_full = zeros(total_dim, total_dim, num_k_points);
    for i = 1:num_k_points
        k_val = k(i);
        H = zeros(total_dim, total_dim);
        E_C_k = params_free.E_cav_0 + params_free.m_eff * (k_val - params_free.k_shift)^2;
        H(1,1) = E_C_k;
        if V == 0
            H(2,2) = params_fixed.E_A1s; H(3,3) = params_free.E_IE0; H(4,4) = params_free.E_B;
            H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
            H(1,3) = params_free.g_IE;  H(3,1) = params_free.g_IE;
            H(1,4) = params_free.g_B;   H(4,1) = params_free.g_B;
        else
            E_IE1 = params_free.E_IE0 + params_free.k_IE * V; E_IE2 = params_free.E_IE0 - params_free.k_IE * V;
            H(2,2) = params_fixed.E_A1s; H(3,3) = E_IE1; H(4,4) = E_IE2; H(5,5) = params_free.E_B;
            H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
            H(1,3) = params_free.g_IE;  H(3,1) = params_free.g_IE;
            H(1,4) = params_free.g_IE2; H(4,1) = params_free.g_IE2;
            H(1,5) = params_free.g_B;   H(5,1) = params_free.g_B;
        end
        [V_eig, D_eig] = eig(H);
        [~, sort_idx] = sort(real(diag(D_eig)));
        V_sorted = V_eig(:, sort_idx);
        Hopfield_full(:, :, i) = abs(V_sorted).^2;
    end

elseif strcmp(model_type, 'Mixed')
    if V == 0, total_dim = 4; else, total_dim = 5; end
    Hopfield_full = zeros(total_dim, total_dim, num_k_points);
    for i = 1:num_k_points
        k_val = k(i);
        E_C_k = params_free.E_cav_0 + params_free.m_eff * (k_val - params_free.k_shift)^2;
        H = zeros(total_dim, total_dim);
        H(1,1) = E_C_k;
        if V == 0
            H_exciton = zeros(3, 3);
            H_exciton(1,1) = params_fixed.E_A1s; H_exciton(2,2) = params_free.E_IE0; H_exciton(3,3) = params_free.E_B;
            H_exciton(1,2) = params_free.W_A1s_IE1; H_exciton(2,1) = params_free.W_A1s_IE1;
            H_exciton(2,3) = params_free.W_B_IE1;   H_exciton(3,2) = params_free.W_B_IE1;
            H(2:4, 2:4) = H_exciton;
            H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
            H(1,4) = params_free.g_B;   H(4,1) = params_free.g_B;
        else
            H_exciton = zeros(4, 4);
            E_IE1 = params_free.E_IE0 + params_free.k_IE * V; E_IE2 = params_free.E_IE0 - params_free.k_IE * V;
            H_exciton(1,1) = params_fixed.E_A1s; H_exciton(2,2) = E_IE1; H_exciton(3,3) = E_IE2; H_exciton(4,4) = params_free.E_B;
            H_exciton(1,2) = params_free.W_A1s_IE1; H_exciton(2,1) = params_free.W_A1s_IE1;
            H_exciton(2,4) = params_free.W_B_IE1;   H_exciton(4,2) = params_free.W_B_IE1;
            if isfield(params_free, 'W_A1s_IE2')
                H_exciton(1,3) = params_free.W_A1s_IE2; H_exciton(3,1) = params_free.W_A1s_IE2;
                H_exciton(3,4) = params_free.W_B_IE2;   H_exciton(4,3) = params_free.W_B_IE2;
            else
                H_exciton(1,3) = params_free.W_A1s_IE1; H_exciton(3,1) = params_free.W_A1s_IE1;
                H_exciton(3,4) = params_free.W_B_IE1;   H_exciton(4,3) = params_free.W_B_IE1;
            end
            H(2:5, 2:5) = H_exciton;
            H(1,2) = params_free.g_A1s; H(2,1) = params_free.g_A1s;
            H(1,5) = params_free.g_B;   H(5,1) = params_free.g_B;
        end
        [V_eig, D_eig] = eig(H);
        [~, sort_idx] = sort(real(diag(D_eig)));
        V_sorted = V_eig(:, sort_idx);
        Hopfield_full(:, :, i) = abs(V_sorted).^2;
    end
end
Hopfield = Hopfield_full;
end
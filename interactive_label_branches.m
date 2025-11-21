function branch_mapping = interactive_label_branches(processedData, final_branches, config, V)
% =========================================================================
%                     interactive_label_branches.m
%                  (Context Update for Simplified Model)
%
%   - 此脚本无需修改代码，但现在会调用简化的哈密顿量，
%     因此将自动显示正确数量（更少）的理论模式。
% =========================================================================

%% --- 1. 准备数据和初始理论曲线 ---
fprintf('\n--- 启动能支交互式标记工具 ---\n');

P_initial = build_param_vectors_for_labeling(config);
k_smooth = linspace(min(processedData.k_axis), max(processedData.k_axis), 401);

% --- V4.3 改动: 根据模型类型调用不同的哈密顿量函数 ---
model_type = config.model.type;
fprintf('标记模式: %s\n', model_type);

if strcmp(model_type, 'Star')
    [E_theo_initial, ~] = hamiltonian_mos2_model(P_initial, k_smooth, config, V);
elseif strcmp(model_type, 'Mixed')
    [E_theo_initial, ~] = hamiltonian_mixed_model(P_initial, k_smooth, config, V);
else
    error('在 interactive_label_branches 中遇到未知的模型类型: %s', model_type);
end
% --- 改动结束 ---
num_theo_branches = size(E_theo_initial, 1);
num_exp_branches = sum(~cellfun(@isempty, final_branches));

%% --- 2. 可视化 ---
fig = figure('Name', '交互式能支标记', 'Position', [100, 100, 900, 700]);
hold on; box on; grid on;

pcolor(processedData.k_axis, processedData.E_axis, processedData.Intensity);
shading flat; set(gca, 'YDir', 'normal'); colormap('hot'); colorbar;

colors_exp = lines(num_exp_branches);
for i = 1:num_exp_branches
    if ~isempty(final_branches{i})
        plot(final_branches{i}(:,1), final_branches{i}(:,2), 'o', ...
            'Color', colors_exp(i,:), 'MarkerFaceColor', colors_exp(i,:), 'MarkerSize', 4, ...
            'DisplayName', sprintf('实验分支 %d', i));
    end
end

colors_theo = parula(num_theo_branches);
for i = 1:num_theo_branches
    plot(k_smooth, E_theo_initial(i,:), '-', 'LineWidth', 2.5, ...
        'Color', colors_theo(i,:), 'DisplayName', sprintf('理论模式 %d', i));
end

title('请为每个【实验分支】指定对应的【理论模式】');
xlabel('波矢 k'); ylabel('能量 E [eV]');
legend('show', 'Location', 'best');
hold off;

%% --- 3. 交互式输入 ---
branch_mapping = zeros(num_exp_branches, 1);
fprintf('\n--- 请根据图像进行标记 ---\n');
fprintf('指南: 请仔细观察图像，判断每一条彩色的【实验分支】数据点，\n');
fprintf('      应该对应到哪一条【理论模式】曲线上。\n\n');
fprintf('输入理论模式的编号 (1-%d)。\n', num_theo_branches);
fprintf('如果某条实验分支不清晰或您不想拟合它，请输入 0 或 -1 来【忽略】它。\n\n');

for i = 1:num_exp_branches
    prompt_str = sprintf('--> 为 [实验分支 %d] 分配理论模式编号: ', i);

    while true
        try
            user_input = input(prompt_str);
            if isempty(user_input) || ~isnumeric(user_input), disp('无效输入, 请输入一个数字。'); continue; end
            user_input = round(user_input(1));

            if (user_input >= 1 && user_input <= num_theo_branches) || user_input <= 0
                branch_mapping(i) = user_input;
                if user_input <= 0
                    fprintf('    实验分支 %d 将被忽略。\n', i);
                else
                    fprintf('    实验分支 %d -> 理论模式 %d。\n', i, user_input);
                end
                break;
            else
                fprintf('输入错误! 编号必须在 1 到 %d 之间, 或 <= 0。\n', num_theo_branches);
            end
        catch
            disp('发生错误，请重试。');
        end
    end
end

fprintf('\n--- 能支标记完成! ---\n');
disp('映射关系:');
disp(branch_mapping');
close(fig);

end

function P_vec = build_param_vectors_for_labeling(config)
    params_def = config.model.params_definition;
    P_vec = [];
    for i = 1:length(params_def)
        p_def = params_def(i);
        P_vec = [P_vec, p_def.initial_guess(1:p_def.length)];
    end
    P_vec = P_vec';
end


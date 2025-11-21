% =========================================================================
%           最终诊断脚本 (V4.0 - 检查总长度)
%
%   目的:
%   1. 加载 fit_results.mat 文件。
%   2. 比较 P_final_vector 的长度 (len_P)
%   3. 与 config.model.params_definition 中所有 'length' 字段的总和
%      (total_len_required)
% =========================================================================

clear; close all; clc;
fprintf('--- 最终诊断脚本 (V4.0 - 检查总长度) ---\n\n');

try
    %% --- 步骤 1: 加载拟合结果文件 ---
    fprintf('--> 步骤 1: 请选择您*最新*出错的 `..._final_fit_results.mat` 文件...\n');
    [fit_fileName, fit_filePath] = uigetfile('*.mat', '请选择 拟合结果文件');
    if isequal(fit_fileName, 0), disp('用户取消。'); return; end
    full_fit_path = fullfile(fit_filePath, fit_fileName);
    
    fprintf('正在加载: %s\n', fit_fileName);
    fit_data = load(full_fit_path, 'fit_results');
    
    %% --- 步骤 2: 提取关键变量 ---
    if ~isfield(fit_data, 'fit_results')
        error('未在文件中找到 `fit_results` 结构体。');
    end
    
    P_final = fit_data.fit_results.P_final_vector;
    config = fit_data.fit_results.config;
    params_def_in_config = config.model.params_definition;
    
    fprintf('    [OK] 已提取 `P_final_vector` 和 `config.model.params_definition`。\n');

    %% --- 步骤 3: [关键诊断] 比较总长度 ---
    fprintf('\n--- [关键诊断] 正在比较参数总长度 ---\n\n');
    
    % 1. P_final (来自拟合结果)
    len_P = length(P_final);
    fprintf('1. P_final_vector 的实际长度 (len_P): %d\n', len_P);

    % 2. Config (来自拟合结果)
    total_len_required = 0;
    fprintf('2. 正在检查 `config.model.params_definition` (共 %d 个条目):\n', length(params_def_in_config));
    
    for k = 1:length(params_def_in_config)
        current_len = params_def_in_config(k).length;
        total_len_required = total_len_required + current_len;
        fprintf('   - 条目 %d (%s): 需要 length = %d\n', k, params_def_in_config(k).name, current_len);
    end
    
    fprintf('\n   -> Config 所需的总长度 (total_len_required): %d\n', total_len_required);

    %% --- 步骤 4: [分析结论] ---
    fprintf('\n--- [分析结论] ---\n');
    
    if len_P == total_len_required
        fprintf('[???] 诊断失败: P 的长度 (%d) 与 Config 所需总长度 (%d) *相符*。\n', len_P, total_len_required);
        fprintf('这与 V2.0 诊断报告的 "长度不足" 错误 绝对矛盾。\n');
        fprintf('如果出现此情况，问题可能出在 `unpack_params_new_model.m` 的第 17 行 逻辑本身。\n');
    else
        fprintf('[!!!] *** 找到根本原因! ***\n');
        fprintf('您的 `P_final_vector` (实际长度 %d) 与其配对的 `config` (期望总长度 %d) 不匹配。\n', len_P, total_len_required);
        fprintf('这*完美证实*了 V2.0 诊断脚本的错误信息: "参数向量P的长度不足..."\n');
        fprintf('因为在 `unpack_params_new_model` 循环的某个点，`p_idx + len - 1` 超过了 %d。\n', len_P);
        fprintf('\n[解决方案]:\n');
        fprintf('您的 `..._final_fit_results.mat` 文件已损坏 (内部数据不同步)。\n');
        fprintf('1. 删除这个损坏的 `..._final_fit_results.mat` 文件。\n');
        fprintf('2. 在 MATLAB 中运行 `clear functions` 和 `which get_config_doping_3X_v_errorbar -all`\n');
        fprintf('   以清除缓存并找到所有冲突的 config 文件。\n');
        fprintf('3. 确保*唯一*的 config 文件 (即您发给我的 V3 版，所有 length=1) 在您的路径上。\n');
        fprintf('4. 重新运行【步骤 A】(`main_mos2_v_errorbar.m`) 以生成一个*全新*的拟合文件。\n');
    end

catch ME
    fprintf('\n--- *** 诊断脚本 V4 运行失败 *** ---\n');
    fprintf('错误信息: %s\n', ME.message);
    fprintf('在文件: %s, 第 %d 行\n', ME.stack(1).name, ME.stack(1).line);
end
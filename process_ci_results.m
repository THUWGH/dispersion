function [std_errors_struct, ci_struct] = process_ci_results(ci_matrix, P_final, config)
%
% 目的: 将 M x 2 的 CI 矩阵转换为命名的 struct
% 需要 config.param_names_in_order 字段!

    if ~isfield(config, 'param_names_in_order')
        warning('Config 文件缺少 "param_names_in_order" 字段。无法生成命名的 Error Bar。');
        std_errors_struct = struct();
        ci_struct = struct();
        return;
    end
    
    param_names = config.param_names_in_order;
    M = length(param_names);
    
    if M ~= length(P_final)
        warning('参数名称列表与 P_final 向量长度不匹配。');
        std_errors_struct = struct();
        ci_struct = struct();
        return;
    end

    std_errors_struct = struct();
    ci_struct = struct();

    for j = 1:M
        name = param_names{j};
        
        % 清理名称以使其成为有效的 struct 字段名
        safe_name = matlab.lang.makeValidName(name); 
        
        lower_bound = ci_matrix(j, 1);
        upper_bound = ci_matrix(j, 2);
        
        % (Fit Value +/- Standard Error)
        % 95% CI (ci_95) 约等于 1.96 * SE
        % SE = (Upper - Lower) / (2 * 1.96)
        std_error = (upper_bound - lower_bound) / (2 * 1.96); 
        
        std_errors_struct.(safe_name) = std_error;
        ci_struct.(safe_name) = [lower_bound, upper_bound];
    end
end
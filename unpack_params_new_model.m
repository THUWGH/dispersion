function params_struct = unpack_params_new_model(P, config)
% =========================================================================
%                       unpack_params_new_model.m
%      将待优化参数向量 P 解包为包含物理参数的结构体。
%      此函数由配置文件动态驱动，与 phase2 版本逻辑完全相同。
% =========================================================================
    params_struct = struct();
    p_idx = 1;
    params_def = config.model.params_definition;

    for i = 1:length(params_def)
        p_def = params_def(i);
        len = p_def.length;

        % 检查向量P的长度是否足够
        if p_idx + len - 1 > length(P)
            error('参数向量P的长度不足以解包所有在config中定义的参数。');
        end
        
        param_value = P(p_idx : p_idx + len - 1);
        p_idx = p_idx + len;

        % 将提取出的值赋给输出结构体的对应字段
        % 转置确保输出为行向量, 方便访问
        params_struct.(p_def.name) = param_value'; 
    end
end

function V = extract_voltage_from_filename(filename)
% =========================================================================
%                  extract_voltage_from_filename.m (V2)
%   使用正则表达式从文件名中提取电压值。
%
%   V2 改进:
%   - 新增支持 'p' 作为小数点分隔符 (例如 "1p7V" -> 1.7)。
%
%   设计用于匹配多种格式, 例如:
%   - "data_10V.txt"      -> 10
%   - "sample_-5.5V.mat"  -> -5.5
%   - "measurement_0V.dat"  -> 0
%   - "2A1p7V_ext.mat"    -> 1.7
% =========================================================================

% 默认电压为0
V = 0;

% 新的正则表达式: 匹配一个可选的负号，后跟数字，数字中间可能包含一个 '.' 或 'p'
expr = '([-]?\d+(?:[p\.]\d+)?)\s*V';

% 在文件名中搜索匹配项
tokens = regexp(filename, expr, 'tokens');

% 如果找到了匹配项
if ~isempty(tokens)
    % 提取捕获的字符串, 例如 "1p7"
    voltage_str = tokens{1}{1};
    
    % 【核心修正】将 'p' 替换为 '.'
    voltage_str_processed = strrep(voltage_str, 'p', '.');
    
    % 将处理后的字符串转换为数值
    V = str2double(voltage_str_processed);
    
    fprintf('从文件名 "%s" 中成功提取电压: %.3f V\n', filename, V);
else
    fprintf('警告: 未能在文件名 "%s" 中找到电压信息。将使用默认电压 V = 0。\n', filename);
end

end

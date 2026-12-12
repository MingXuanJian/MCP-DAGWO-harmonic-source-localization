function T = extract_summary_table(results, scenarioName, scenarioValue)
%EXTRACT_SUMMARY_TABLE Convert result struct to a compact table row set.
% Duplicate method names are ignored. This is useful for ablation results
% where MCP-DAGWO-raw may appear both as a baseline variant and as the raw
% proposed method field.

    if nargin < 2, scenarioName = "Case"; end
    if nargin < 3, scenarioValue = "Main"; end

    methodNames = {};
    TP = []; FP = []; FN = []; Precision = []; Recall = []; MSE = []; RelRes = []; Support = {};

    if isfield(results,'baseline')
        baseFields = fieldnames(results.baseline);
        for i = 1:numel(baseFields)
            f = baseFields{i};
            out = results.baseline.(f);
            [methodNames,TP,FP,FN,Precision,Recall,MSE,RelRes,Support] = ...
                append_row_unique(methodNames,TP,FP,FN,Precision,Recall,MSE,RelRes,Support, out.name, out);
        end
    end

    if isfield(results,'MCP_DAGWO_raw')
        [methodNames,TP,FP,FN,Precision,Recall,MSE,RelRes,Support] = ...
            append_row_unique(methodNames,TP,FP,FN,Precision,Recall,MSE,RelRes,Support, results.MCP_DAGWO_raw.name, results.MCP_DAGWO_raw);
    end

    if isfield(results,'MCP_DAGWO')
        [methodNames,TP,FP,FN,Precision,Recall,MSE,RelRes,Support] = ...
            append_row_unique(methodNames,TP,FP,FN,Precision,Recall,MSE,RelRes,Support, results.MCP_DAGWO.name, results.MCP_DAGWO);
    end

    n = numel(methodNames);
    if isfield(results,'cfg') && isfield(results.cfg,'networkName')
        networkName = string(results.cfg.networkName);
    elseif isfield(results,'cfg') && isfield(results.cfg,'network')
        networkName = string(results.cfg.network);
    else
        networkName = "Unknown";
    end
    T = table( ...
        repmat(networkName,n,1), repmat(string(scenarioName),n,1), repmat(string(scenarioValue),n,1), string(methodNames(:)), ...
        TP(:), FP(:), FN(:), Precision(:), Recall(:), MSE(:), RelRes(:), string(Support(:)), ...
        'VariableNames', {'Network','Scenario','Value','Method','TP','FP','FN','Precision','Recall','MSE','RelRes','Support'} ...
    );
end

function [methodNames,TP,FP,FN,Precision,Recall,MSE,RelRes,Support] = append_row_unique(methodNames,TP,FP,FN,Precision,Recall,MSE,RelRes,Support, name, out)
    nameChar = char(name);
    if any(strcmp(methodNames,nameChar))
        return;
    end
    m = out.metricsTopK;
    methodNames{end+1,1} = nameChar;
    TP(end+1,1) = m.TP;
    FP(end+1,1) = m.FP;
    FN(end+1,1) = m.FN;
    Precision(end+1,1) = m.precision;
    Recall(end+1,1) = m.recall;
    MSE(end+1,1) = m.mse;
    RelRes(end+1,1) = m.relRes;
    Support{end+1,1} = mat2str(out.supportTopK);
end

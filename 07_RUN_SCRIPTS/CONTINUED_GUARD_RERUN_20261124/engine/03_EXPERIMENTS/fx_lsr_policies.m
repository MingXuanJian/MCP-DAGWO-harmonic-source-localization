function [policyResults,T]=fx_lsr_policies(cd,cfg,c,raw,full,opt)
%FX_LSR_POLICIES Controlled 3-policy candidate-construction mechanism.
% Timing is incremental only: common upstream S1/S2 search is shared and
% therefore excluded; policy candidate construction + fixed-support fit
% is timed, while metric evaluation is separate.
policies={'amplitude','amp_topology','amp_topology_correlation'};
policyResults=struct();policyResults.Timing=struct();T=table();
for k=1:numel(policies)
    policy=policies{k};
    tPolicy=tic;
    cand=pub_lsr_candidates(raw.supportTopK,raw.I_pre, ...
        cd.model,cd.line_data,cfg,opt,policy);
    [support,I,info]=fx_policy_refine(cand,raw.supportTopK, ...
        cd.Z_meas,cd.U_meas,cfg.node_num,opt);
    policySeconds=toc(tPolicy);
    tEval=tic;
    met=evaluate_localization(I,cd.I_true,support,cfg.source_nodes,cd.Z_meas,cd.U_meas);
    evalSeconds=toc(tEval);
    field=matlab.lang.makeValidName(policy);
    policyResults.(field)=struct('name',policy,'candidate_set',cand, ...
        'initial_support',raw.supportTopK,'final_support',support, ...
        'I_est',I,'metrics',met,'refineInfo',info);
    policyResults.Timing.(field)=struct('PolicyIncrementalSeconds',policySeconds, ...
        'EvaluationSeconds',evalSeconds);
    Q=table(string(cfg.network),"LSR",string(c.Key),string(policy), ...
        met.TP,met.FP,met.FN,met.precision,met.recall,met.mse,met.relRes, ...
        string(mat2str(support)), ...
        'VariableNames',{'Network','Scenario','Value','Method','TP','FP','FN', ...
        'Precision','Recall','MSE','RelRes','Support'});
    T=[T;Q]; %#ok<AGROW>
end
end

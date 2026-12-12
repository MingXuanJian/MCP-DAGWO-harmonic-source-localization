function T=pub_lsr_comparison(results,c)
% Same original support_refinement_exhaustive.m and original score,
% comparing ONLY deterministic candidate construction policies.
cfg=results.cfg;opt=results.opt;cd=results.caseData;model=results.model;
raw=results.MCP_DAGWO_raw;
Ipre=raw.I_pre;
policies={'amplitude','amp_topology','amp_topology_correlation'};
rows=cell(numel(policies),1);
for k=1:numel(policies)
    mode=policies{k};
    candidates=pub_lsr_candidates(raw.supportTopK,Ipre,model,cd.line_data,cfg,opt,mode);
    [sup,~]=support_refinement_exhaustive(candidates,raw.supportTopK,cd.Z_meas,cd.U_meas,cfg,opt);
    Iest=debias_real_nonnegative_ridge(cd.Z_meas,cd.U_meas,sup,cfg.node_num,opt);
    met=evaluate_localization(Iest,cd.I_true,sup,cfg.source_nodes,cd.Z_meas,cd.U_meas);
    rows{k}=struct('name',mode,'supportTopK',sup,'metricsTopK',met,'I_final_topK',Iest);
end
T=table();
for k=1:numel(rows)
    r=rows{k};m=r.metricsTopK;
    t=table(string(cfg.network),"LSR",string(c.Key),string(r.name), ...
        m.TP,m.FP,m.FN,m.precision,m.recall,m.mse,m.relRes,string(mat2str(r.supportTopK)), ...
        'VariableNames',{'Network','Scenario','Value','Method','TP','FP','FN','Precision','Recall','MSE','RelRes','Support'});
    T=[T;t]; %#ok<AGROW>
end
end

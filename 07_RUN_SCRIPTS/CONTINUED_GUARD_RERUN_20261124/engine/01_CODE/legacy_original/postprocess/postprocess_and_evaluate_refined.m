function out = postprocess_and_evaluate_refined(name,q,model,Z_meas,U_meas,I_true,cfg,opt,line_data)
    % Local support replacement refinement (LSR).
    % It starts from the MCP-DAGWO amplitude Top-K support, builds a candidate
    % set using high-amplitude nodes, measurement nodes, and topology-neighbor
    % nodes, then selects the best K-node support by ridge-debiased residual.
    I_pre = q_to_full_current(q,model);
    mag = abs(I_pre); mag(cfg.fixed_nodes) = -inf;
    [~,idx] = sort(mag,'descend');
    supportInitial = sort(idx(1:cfg.K_known));

    candidateSet = build_refine_candidate_set(q,model,cfg,opt,line_data,supportInitial);
    [supportRefined, refineInfo] = support_refinement_exhaustive(candidateSet,supportInitial,Z_meas,U_meas,cfg,opt);

    I_final_refined = debias_real_nonnegative_ridge(Z_meas,U_meas,supportRefined,cfg.node_num,opt);
    metricsRefined = evaluate_localization(I_final_refined,I_true,supportRefined,cfg.source_nodes,Z_meas,U_meas);

    % Also keep the unrefined threshold result for engineering reference.
    supportThr = find(abs(I_pre) >= opt.finalThreshold);
    supportThr = setdiff(supportThr(:)',cfg.fixed_nodes);
    if isempty(supportThr), supportThr = supportInitial; end
    I_final_thr = debias_real_nonnegative_ridge(Z_meas,U_meas,supportThr,cfg.node_num,opt);
    metricsThr = evaluate_localization(I_final_thr,I_true,supportThr,cfg.source_nodes,Z_meas,U_meas);

    fprintf('\n---------- %s ----------\n',name);
    fprintf('Initial Top-K support : %s\n',mat2str(supportInitial));
    fprintf('Candidate set         : %s\n',mat2str(candidateSet));
    fprintf('Refined support       : %s\n',mat2str(supportRefined));
    fprintf('Threshold support     : %s\n',mat2str(supportThr));
    fprintf('Refined MSE           : %.6e | RelRes: %.6e | TP=%d FP=%d FN=%d\n',metricsRefined.mse,metricsRefined.relRes,metricsRefined.TP,metricsRefined.FP,metricsRefined.FN);
    fprintf('Threshold MSE         : %.6e | RelRes: %.6e | TP=%d FP=%d FN=%d\n',metricsThr.mse,metricsThr.relRes,metricsThr.TP,metricsThr.FP,metricsThr.FN);
    fprintf('Support search score  : %.6e | tested combinations: %d\n',refineInfo.bestScore,refineInfo.numCombinations);

    fprintf('%-6s %-18s %-18s %-10s\n','Node','True(A)','Est-Refined(A)','AbsErr');
    fprintf('------------------------------------------------------------\n');
    displayNodes = unique(sort([cfg.source_nodes(:); supportRefined(:)]));
    for k = 1:numel(displayNodes)
        n = displayNodes(k);
        trueStr = sprintf('%.4f%+.4fj',real(I_true(n)),imag(I_true(n)));
        estStr = sprintf('%.4f%+.4fj',real(I_final_refined(n)),imag(I_final_refined(n)));
        err = abs(I_final_refined(n)-I_true(n)); mark='';
        if ismember(n,cfg.source_nodes), mark='*'; end
        fprintf('%-6d %-18s %-18s %-10.4f %s\n',n,trueStr,estStr,err,mark);
    end
    fprintf('------------------------------------------------------------\n');

    % Keep field names compatible with previous plotting code.
    out.name = name; out.q = q; out.I_pre = I_pre;
    out.supportTopK = supportRefined; out.supportInitial = supportInitial;
    out.supportThr = supportThr; out.candidateSet = candidateSet;
    out.I_final_topK = I_final_refined; out.I_final_refined = I_final_refined;
    out.I_final_thr = I_final_thr; out.metricsTopK = metricsRefined;
    out.metricsRefined = metricsRefined; out.metricsThr = metricsThr;
    out.refineInfo = refineInfo;
end

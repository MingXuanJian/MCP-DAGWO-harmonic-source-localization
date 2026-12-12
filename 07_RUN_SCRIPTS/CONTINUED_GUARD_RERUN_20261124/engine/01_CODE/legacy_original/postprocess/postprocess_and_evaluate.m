function out = postprocess_and_evaluate(name,q,model,Z_meas,U_meas,I_true,cfg,opt)
    I_pre = q_to_full_current(q,model);
    mag = abs(I_pre); mag(cfg.fixed_nodes) = -inf;
    [~,idx] = sort(mag,'descend');
    supportTopK = sort(idx(1:cfg.K_known));
    supportThr = find(abs(I_pre) >= opt.finalThreshold);
    supportThr = setdiff(supportThr(:)',cfg.fixed_nodes);
    if isempty(supportThr), supportThr = supportTopK; end
    I_final_topK = debias_real_nonnegative_ridge(Z_meas,U_meas,supportTopK,cfg.node_num,opt);
    I_final_thr  = debias_real_nonnegative_ridge(Z_meas,U_meas,supportThr,cfg.node_num,opt);
    metricsTopK = evaluate_localization(I_final_topK,I_true,supportTopK,cfg.source_nodes,Z_meas,U_meas);
    metricsThr  = evaluate_localization(I_final_thr,I_true,supportThr,cfg.source_nodes,Z_meas,U_meas);

    fprintf('\n---------- %s ----------\n',name);
    fprintf('Top-K support      : %s\n',mat2str(supportTopK));
    fprintf('Threshold support  : %s\n',mat2str(supportThr));
    fprintf('Top-K MSE          : %.6e | RelRes: %.6e | TP=%d FP=%d FN=%d\n',metricsTopK.mse,metricsTopK.relRes,metricsTopK.TP,metricsTopK.FP,metricsTopK.FN);
    fprintf('Threshold MSE      : %.6e | RelRes: %.6e | TP=%d FP=%d FN=%d\n',metricsThr.mse,metricsThr.relRes,metricsThr.TP,metricsThr.FP,metricsThr.FN);
    fprintf('%-6s %-18s %-18s %-10s\n','Node','True(A)','Est-TopK(A)','AbsErr');
    fprintf('------------------------------------------------------------\n');
    displayNodes = unique(sort([cfg.source_nodes(:); supportTopK(:)]));
    for k = 1:numel(displayNodes)
        n = displayNodes(k);
        trueStr = sprintf('%.4f%+.4fj',real(I_true(n)),imag(I_true(n)));
        estStr = sprintf('%.4f%+.4fj',real(I_final_topK(n)),imag(I_final_topK(n)));
        err = abs(I_final_topK(n)-I_true(n)); mark='';
        if ismember(n,cfg.source_nodes), mark='*'; end
        fprintf('%-6d %-18s %-18s %-10.4f %s\n',n,trueStr,estStr,err,mark);
    end
    fprintf('------------------------------------------------------------\n');
    out.name = name; out.q = q; out.I_pre = I_pre; out.supportTopK = supportTopK; out.supportThr = supportThr;
    out.I_final_topK = I_final_topK; out.I_final_thr = I_final_thr; out.metricsTopK = metricsTopK; out.metricsThr = metricsThr;
end

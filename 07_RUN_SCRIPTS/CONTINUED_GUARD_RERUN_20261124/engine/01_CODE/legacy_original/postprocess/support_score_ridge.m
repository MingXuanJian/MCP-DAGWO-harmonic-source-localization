function [score,I_est] = support_score_ridge(support,Z_meas,U_meas,cfg,opt)
    I_est = debias_real_nonnegative_ridge(Z_meas,U_meas,support,cfg.node_num,opt);
    relRes = norm(U_meas - Z_meas*I_est)/(norm(U_meas)+eps);

    % Optional conditioning penalty. Default is 0 so residual dominates.
    AS = [real(Z_meas(:,support)); imag(Z_meas(:,support))];
    G = AS'*AS;
    condPenalty = log10(1 + cond(G + opt.debiasRidgeAlpha*eye(size(G))));
    score = relRes^2 + opt.refineCondPenalty*condPenalty;
    if ~isfinite(score), score = 1e50; end
end

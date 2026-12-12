function I_final = debias_real_nonnegative_ridge(Z_meas,U_meas,support,node_num,opt)
    I_final = zeros(node_num,1); support = unique(support(:)');
    if isempty(support), return; end
    AS = [real(Z_meas(:,support)); imag(Z_meas(:,support))];
    y = [real(U_meas); imag(U_meas)];
    G = AS'*AS;
    alpha = opt.debiasRidgeAlpha*trace(G)/max(1,size(G,1));
    if ~isfinite(alpha) || alpha <= 0, alpha = opt.debiasRidgeAlpha; end
    coef = (G + alpha*eye(size(G))) \ (AS'*y);
    coef = max(coef,0);
    I_final(support) = coef + 0j;
end

function I_full = q_to_full_current(q,model)
    q = q(:); Iphy = q ./ model.scaleVec(:);
    I_full = zeros(model.node_num,1); I_full(model.var_nodes) = max(Iphy,0) + 0j;
end

%% ========================================================================
% Baseline solvers
% ========================================================================

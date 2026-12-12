function model = build_real_nonnegative_model_normalized(Z_meas,U_meas,fixed_nodes)
    node_num = size(Z_meas,2); all_nodes = 1:node_num; var_nodes = setdiff(all_nodes,fixed_nodes);
    A_raw = [real(Z_meas(:,var_nodes)); imag(Z_meas(:,var_nodes))];
    y = [real(U_meas); imag(U_meas)];
    scaleVec = sqrt(sum(A_raw.^2,1))'; scaleVec(scaleVec < 1e-12) = 1;
    A = A_raw ./ scaleVec';
    model.node_num = node_num; model.fixed_nodes = fixed_nodes; model.var_nodes = var_nodes;
    model.A_raw = A_raw; model.A = A; model.y = y; model.yEnergy = sum(y.^2)+eps;
    model.scaleVec = scaleVec(:); model.dim = numel(var_nodes);
end

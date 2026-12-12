function B = build_selection_matrix(meas_nodes,node_num)
    M = numel(meas_nodes); B = zeros(M,node_num);
    for k = 1:M, B(k,meas_nodes(k)) = 1; end
end

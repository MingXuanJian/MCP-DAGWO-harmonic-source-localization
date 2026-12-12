function q = identity_repair(q,lb,ub)
%IDENTITY_REPAIR Bound-only repair for ablation variants without MCP shrinkage.
    q = q(:)';
    q = BoundClampRow(q,lb,ub);
end

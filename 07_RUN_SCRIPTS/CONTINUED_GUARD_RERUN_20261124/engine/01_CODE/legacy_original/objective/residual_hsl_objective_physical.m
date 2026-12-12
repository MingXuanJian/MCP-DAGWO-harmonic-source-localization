function cost = residual_hsl_objective_physical(q,model,opt)
%RESIDUAL_HSL_OBJECTIVE_PHYSICAL Residual-only objective for ablation.
% This version intentionally removes MCP sparse regularization.
    q = q(:);
    residual = model.y - model.A*q;
    cost = sum(residual.^2)/(model.yEnergy+eps);
    if ~isfinite(cost), cost = 1e50; end
end

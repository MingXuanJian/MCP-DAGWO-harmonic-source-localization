function cost = mcp_hsl_objective_physical(q,model,opt)
    q = q(:);
    residual = model.y - model.A*q;
    term_res = sum(residual.^2)/(model.yEnergy+eps);
    Iphy = q ./ model.scaleVec(:);
    rho = mcp_penalty(abs(Iphy),opt.lambdaMCP,opt.gammaMCP);
    term_mcp = sum(rho)/model.dim;
    term_l2 = sum(Iphy.^2)/model.dim;
    cost = opt.wResidual*term_res + opt.wMCP*term_mcp + opt.wL2*term_l2;
    if ~isfinite(cost), cost = 1e50; end
end

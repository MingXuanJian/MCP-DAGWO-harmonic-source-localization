function opt = mcp_dagwo_final_options(cfg)
%MCP_DAGWO_FINAL_OPTIONS Frozen baseline settings from the verified V5/V7.
% These numbers are the research configuration, not universal hyperparameters.
    N = cfg.node_num; K = cfg.K_known;
    opt.nPop = 90; opt.MaxIter = 600;
    if N > 33, opt.nPop = 110; opt.MaxIter = 750; end
    opt.Imax = 2.5;
    opt.lambdaMCP = 0.015; opt.gammaMCP = 4.0;
    opt.wResidual = 1.0; opt.wMCP = 0.45; opt.wL2 = 1e-7;
    opt.proxLambda0 = 0.015; opt.proxLambdaFinal = 0.003;
    opt.maxSupport = max(12, 2*K+2);
    opt.omegaMin = 0.35; opt.omegaMax = 1.25;
    opt.debiasRidgeAlpha = 1e-5;
    opt.refineNeighborDepth = 1;
    if N > 33, opt.refineNeighborDepth = 2; end
    opt.doPlots = false; opt.verbose = false;
    % Derived settings exactly as in V5 + V7 source.
    opt = mcp_v7_settings(opt,cfg);
    % CRITICAL: frozen V5 S1 + ORIGINAL S2, not V2's experimental ProxElite.
    opt.v2PhysicalGuidance = true;
    opt.v2ObjectiveProx = false;
    opt.v2EliteDiversity = false;
    assert(opt.v2PhysicalGuidance && ~opt.v2ObjectiveProx && ~opt.v2EliteDiversity);
    assert(opt.v7EnableScreen);
end

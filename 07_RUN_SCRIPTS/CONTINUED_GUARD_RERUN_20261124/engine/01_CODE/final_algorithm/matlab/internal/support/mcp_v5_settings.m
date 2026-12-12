function opt = mcp_v5_settings(opt,cfg)
%MCP_V5_SETTINGS Frozen exploratory S3 settings. No labels or test MSE used.
% S1: V2 physical residual guidance, S2: ORIGINAL MCP shrink/elite.
% S3: one broad topology/residual pool, single-node swaps, optional ONE refresh.
% The capacity depends only on total network size, not true source locations.
    opt=mcp_v2_settings(opt,cfg);
    opt.v5BaseCap=min(cfg.node_num-numel(cfg.fixed_nodes),max(cfg.K_known,opt.v2CandidateCap));
    n=cfg.node_num-numel(cfg.fixed_nodes);
    if n<=40
        opt.v5PoolCap=min(n,24);
    elseif n<=80
        opt.v5PoolCap=min(n,42);
    else
        opt.v5PoolCap=min(n,55);
    end
    opt.v5FitBudget=260;               % total including matched Fixed14 anchor
    opt.v5MaxPasses=2;                % at most two greedy passes
    opt.v5FitsPerPass=70;             % new fits, not candidate proposals
    opt.v5RefreshOnce=true;          % only after an accepted first-pass move
    opt.v5ScoreTolerance=1e-11;      % numerical comparison threshold
    opt.v5GuardRelative=0.02;        % exploratory guard, not a guarantee
    opt.v5NoiseFraction=0.05;        % fraction of nominal normalized noise energy
    opt.v5GuardAbsolute=1e-10;
    opt.v5NeighborDepth=2;            % expanded S3 only; baseline depth unchanged
end

function opt=mcp_v2_settings(opt,cfg)
% Pre-registered pilot settings; do not retune on test labels.
    opt.v2KnownK=cfg.K_known;
    opt.v2PhysicalGuidance=true;
    opt.v2MoveScale=0.025;
    opt.v2ObjectiveProx=true;
    opt.v2ProxStepFraction=0.85;
    opt.v2KeepOriginalSupportCap=true;
    opt.v2EliteDiversity=true;
    opt.v2EliteSlack=0.20;
    opt.v2MinJaccard=0.20;
    opt.v2CandidateCap=min(cfg.node_num-1,max(12,2*cfg.K_known+4));
    opt.v2LocalPasses=3;
    opt.v2SupportFitBudget=260;
    opt.doPlots=false;opt.verbose=false;
end

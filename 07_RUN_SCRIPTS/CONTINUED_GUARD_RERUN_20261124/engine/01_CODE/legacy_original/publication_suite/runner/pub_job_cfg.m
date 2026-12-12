function [cfg,opt]=pub_job_cfg(net,c,quick)
if strcmp(net,'IEEE123'),[cfg,opt]=pub_ieee123_preset(c.M);
else,[cfg,opt]=default_config(net);cfg.meas_nodes=get_measurement_set(c.M,net);end
cfg.SNR_dB=c.SNR;
if strcmp(net,'IEEE33') && c.K~=5
    cfg.source_nodes=cfg.sourcePool(1:c.K);
end
cfg.K_known=numel(cfg.source_nodes);
opt.maxSupport=max(12,2*cfg.K_known+2);
opt.lambdaMCP=c.Lambda;opt.gammaMCP=c.Gamma;
opt.proxLambda0=c.Lambda;
if abs(c.Lambda-0.015)<1e-10,opt.proxLambdaFinal=0.003;
else,opt.proxLambdaFinal=max(0.005,0.2*c.Lambda);end
opt.doPlots=false;opt.verbose=false;
% Formal original algorithm budget 30 independent starts nested per trial.
if quick
 opt.RunTimes=1;opt.nPop=min(opt.nPop,12);opt.MaxIter=15;
 opt.refineTopCandidateCount=6;opt.refineMaxCandidates=16;
 opt.refineMaxCombinations=300;opt.refineBeamWidth=20;
 opt.refineBeamCandidateLimit=18;opt.refineLocalSwapPasses=1;
end
end

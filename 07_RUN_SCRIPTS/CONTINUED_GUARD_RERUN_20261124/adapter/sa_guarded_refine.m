function [S,I,diag]=sa_guarded_refine(q,allQ,model,cfg,opt,lineData,Z,U)
% Frozen research candidate: old S3 strong-gain incumbent, predictive guard
% on ambiguous small-gain cases. Same rules across networks and conditions.
% This is the GuardBeam candidate, NOT SequentialGuard or an oracle blend.
    physical=max(0,q(:)./model.scaleVec(:));
    rank=sortrows([-physical,model.var_nodes(:)],[1 2]);Sraw=sort(rank(1:cfg.K_known,2)');
    clock=tic;
    Iraw=mcp_v2_nnls_ridge(Z,U,Sraw,cfg.node_num,opt);
    [SF,IF,old]=mcp_v7_screened_refine(q,model,cfg,opt,lineData,Z,U,Sraw);
    rawScore=norm(U(:)-Z*Iraw)^2/(norm(U)^2+eps);
    fullScore=norm(U(:)-Z*IF)^2/(norm(U)^2+eps);
    guard=max([opt.v5GuardAbsolute,opt.v5GuardRelative*rawScore,opt.v5NoiseFraction*10^(-cfg.SNR_dB/10)]);
    beam=struct();predictive=struct();beamFits=0;predFits=0;projectCount=0;
    if rawScore-fullScore>guard
        S=SF;I=IF;reason='original Full gives substantial residual improvement';
    else
        settings=struct('FitBudget',260,'BeamWidth',3,'Rounds',6, ...
            'ProposalsPerRemoval',4,'SeedCap',4,'CVShortlist',6,'ComputeCV',false);
        beam=sa_refine(q,allQ,model,cfg,opt,lineData,Z,U,settings);
        predictive=sa_predictive_guard(Z,U,Sraw,SF,beam.supports(beam.cvShortlist,:),opt,cfg.SNR_dB);
        S=predictive.support;I=predictive.current;reason=predictive.reason;
        beamFits=beam.fitCount;predFits=predictive.fitCount;projectCount=beam.projectionCount;
    end
    diag=struct('rawSupport',Sraw,'rawCurrent',Iraw,'frozenSupport',SF,'frozenCurrent',IF, ...
        'frozenDiagnostics',old,'rawScore',rawScore,'fullScore',fullScore, ...
        'guard',guard,'reason',reason,'beam',beam,'predictive',predictive, ...
        'originalS3Fits',old.fitCount,'originalS3VirtualFits',old.virtualFitCount, ...
        'beamFits',beamFits,'predictiveFits',predFits,'projectionCount',projectCount, ...
        'totalBoundedFitsIncludingRaw',1+old.fitCount+beamFits+predFits, ...
        'seconds',toc(clock),'truthUsed',false,'networkSpecificBranches',false, ...
        'TaskMetricMonotonicityGuaranteed',false);
end

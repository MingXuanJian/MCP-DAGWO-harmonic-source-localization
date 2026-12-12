function [raw,full,searchData,algorithmOpt]=rr_solve(cd,cfg,c,quick,ctx,net,rep)
%RR_SOLVE 30 unchanged S1/S2 starts followed by one ContinuedGuard S3.
% Timing convention:
% Preprocess = method-specific model/options/initialization;
% Solver = all optimizer starts;
% Postprocess = support extraction, raw refit and (full method) S3;
% Evaluation = metric calculation, reported separately and excluded from runtime.
Z=cd.Z_meas;U=cd.U_meas;line=cd.line_data;
N=cfg.node_num;K=cfg.K_known;fixed=cfg.fixed_nodes;

tPre=tic;
subcfg=struct('node_num',N,'fixed_nodes',fixed,'K_known',K,'SNR_dB',c.SNR);
algorithmOpt=mcp_dagwo_final_options(subcfg);
assert(isfinite(c.Lambda)&&c.Lambda>0 && isfinite(c.Gamma)&&c.Gamma>1);
algorithmOpt.lambdaMCP=c.Lambda;
algorithmOpt.gammaMCP=c.Gamma;
algorithmOpt.proxLambda0=c.Lambda;
if abs(c.Lambda-.015)<1e-12,algorithmOpt.proxLambdaFinal=.003;
else,algorithmOpt.proxLambdaFinal=max(.005,.2*c.Lambda);end
assert(algorithmOpt.v2PhysicalGuidance && ~algorithmOpt.v2ObjectiveProx && ...
    ~algorithmOpt.v2EliteDiversity && algorithmOpt.v7EnableScreen);
if quick
    algorithmOpt.nPop=12;algorithmOpt.MaxIter=15;starts=1;
else
    starts=30;
end
% The normalized measurement model is built once in fx_network_case and
% shared by every method. Reuse it here so shared input preparation is not
% charged only to MCP-DAGWO.
model=cd.model;
assert(all(model.var_nodes>=1) && model.dim==N-numel(fixed));
optionSeconds=toc(tPre);

state=rr_search(cd,cfg,algorithmOpt,c,ctx,net,rep,true,true,starts);
allStarts=state.allRuns;scoreBest=state.bestScore;posBest=state.q;
traceBest=state.bestCurve;bestRun=state.bestRun;solverSeconds=state.solverSeconds;
preprocessSeconds=optionSeconds+state.preprocessSeconds;

% Raw support extraction and its fixed-support nonnegative refit.
tRawPost=tic;
physical=max(0,posBest(:)./model.scaleVec(:));
ranking=sortrows([-physical,model.var_nodes(:)],[1,2]);
S0=sort(ranking(1:K,2)');
Iraw=mcp_v2_nnls_ridge(Z,U,S0,N,algorithmOpt);
Ipre=q_to_full_current(posBest,model);
rawPostSeconds=toc(tRawPost);

% Full-method S3 is timed separately and is included in full RuntimeSeconds.
refClock=tic;
qr=cellfun(@(z)z.pos(:)',allStarts,'UniformOutput',false);allQ=vertcat(qr{:});
[Sfull,Ifull,refDiag]=cg_refine(posBest,allQ,model,subcfg,algorithmOpt,line,Z,U);
assert(isequal(S0,refDiag.base.rawSupport) && norm(Iraw-refDiag.base.rawCurrent,inf)<1e-12);
refineSeconds=toc(refClock);
assert(numel(Sfull)==K && all(Ifull>=-1e-8) && ...
    all(Ifull<=algorithmOpt.Imax+1e-8));

% Evaluation is outside the algorithm runtime boundary.
tEvalRaw=tic;
metRaw=evaluate_localization(Iraw,cd.I_true,S0,cfg.source_nodes,Z,U);
evaluationSecondsRaw=toc(tEvalRaw);
tEvalFull=tic;
metFull=evaluate_localization(Ifull,cd.I_true,Sfull,cfg.source_nodes,Z,U);
evaluationSecondsFull=toc(tEvalFull);

raw=struct('name','MCP-DAGWO-raw','q',posBest,'I_pre',Ipre, ...
    'supportTopK',S0(:)','I_final_topK',Iraw(:),'metricsTopK',metRaw);
full=struct('name','MCP-DAGWO','q',posBest,'I_pre',Ipre, ...
    'supportInitial',S0(:)','supportTopK',sort(Sfull(:)'), ...
    'I_final_topK',Ifull(:),'I_final_refined',Ifull(:), ...
    'metricsTopK',metFull,'metricsRefined',metFull,'refineInfo',refDiag);

rawRuntime=preprocessSeconds+solverSeconds+rawPostSeconds;
fullPostSeconds=rawPostSeconds+refineSeconds;
fullRuntime=preprocessSeconds+solverSeconds+fullPostSeconds;
searchData=struct( ...
    'PreprocessSeconds',preprocessSeconds, ...
    'SolverSeconds',solverSeconds, ...
    'RawPostprocessSeconds',rawPostSeconds, ...
    'PostprocessSeconds',fullPostSeconds, ...
    'RefinementSeconds',refineSeconds, ...
    'EvaluationSecondsRaw',evaluationSecondsRaw, ...
    'EvaluationSecondsFull',evaluationSecondsFull, ...
    'rawMethodSeconds',rawRuntime, ...
    'totalMethodSeconds',fullRuntime, ...
    'bestScore',scoreBest,'bestRun',bestRun, ...
    'bestCurve',traceBest,'bestPosition',posBest, ...
    'allRuns',{allStarts},'numStarts',starts, ...
    'selectionRule','lowest MCP objective across starts; one ContinuedGuard S3 with all starts available', ...
    'model',model,'initialSupport',S0(:)', ...
    'checkpointFile',state.file,'searchComputedInThisBatch',true, ...
    'totalSearchSeconds',solverSeconds, ...
    'winnerRefinementSeconds',refineSeconds);
end

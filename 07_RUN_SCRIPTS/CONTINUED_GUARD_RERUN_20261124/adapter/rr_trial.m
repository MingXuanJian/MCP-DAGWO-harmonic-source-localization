function [res,T,seed]=rr_trial(root,stage,net,c,rep,quick,ctx)
%RR_TRIAL Shared input, frozen ContinuedGuard method, and unchanged comparisons.
inputClock=tic;
[cd,cfg,optOld]=fx_network_case(root,net,c,rep);
seed=fx_input_seed(net,c.M,c.SNR,c.K,rep);
sharedInputPreparationSeconds=toc(inputClock);
if quick,optOld.RunTimes=1;optOld.nPop=12;optOld.MaxIter=15;end
[raw,full,searchData,newopt]=rr_solve(cd,cfg,c,quick,ctx,net,rep);
res=struct('cfg',cfg,'opt',newopt,'oldBaselineOptions',optOld, ...
    'caseData',cd,'model',cd.model,'Z_meas',cd.Z_meas, ...
    'U_meas',cd.U_meas,'I_true',cd.I_true, ...
    'MCP_DAGWO_raw',raw,'MCP_DAGWO',full, ...
    'allRuns',{searchData.allRuns},'bestCurve',searchData.bestCurve, ...
    'search',searchData,'inputSeed',seed, ...
    'sharedInputPreparationSeconds',sharedInputPreparationSeconds, ...
    'timingSchema','R3.1 Runtime=Preprocess+Solver+Postprocess; Evaluation separate', ...
    'algorithmVersion','V5-S1 + original-S2 + ContinuedGuard-S3');
switch stage
    case {'main','measurement','snr','sourcecount'}
        [base,baseDiag]=fx_baselines(cd,cfg,optOld,quick);
        res.baseline=base;res.baselineDiagnostics=baseDiag;
        T=extract_summary_table(res,stage,c.Key);
    case 'ablation'
        [base,abDiag]=fx_ablation_baselines(cd,cfg,optOld,quick);
        res.baseline=base;res.ablationDiagnostics=abDiag;
        T=extract_summary_table(res,stage,c.Key);
    case 'parameter'
        T=extract_summary_table(res,stage,c.Key);
    case 'lsr'
        [res.lsrPolicies,T]=fx_lsr_policies(cd,cfg,c,raw,full,newopt);
    otherwise,error('Unknown stage %s',stage);
end

% Unified timing schema. RuntimeSeconds excludes metric evaluation and
% includes method-specific preprocessing + solver + postprocessing.
n=height(T);
T.SharedInputPreparationSeconds=repmat(sharedInputPreparationSeconds,n,1);
T.PreprocessSeconds=nan(n,1);
T.SolverSeconds=nan(n,1);
T.PostprocessSeconds=nan(n,1);
T.EvaluationSeconds=nan(n,1);
T.RuntimeSeconds=nan(n,1);
T.SearchSeconds=nan(n,1);
T.RefinementSeconds=nan(n,1);
T.PolicyIncrementalSeconds=nan(n,1);
T.NumStarts=nan(n,1);
T.TimingScope=repmat("end_to_end_algorithm",n,1);

% Original comparison methods: solver and common Top-K/debias postprocess
% are separately timed; metric evaluation is not included in RuntimeSeconds.
if isfield(res,'baselineDiagnostics') && isfield(res.baselineDiagnostics,'Timing')
    diag=res.baselineDiagnostics;
    keys=fieldnames(diag.Timing);
    for ii=1:numel(keys)
        key=keys{ii}; tm=diag.Timing.(key);
        switch key
            case 'LASSO', method='FISTA-LASSO';
            case 'ElasticNet', method='Elastic-Net';
            case 'StandardGWO', method='GWO-MCP';
            case 'PSO', method='PSO-MCP';
            case 'OMP'
                method='OMP';
                if isfield(diag,'SparseBaseline') && strcmp(diag.SparseBaseline.used,'NN-SP')
                    method='NN-SP';
                end
            otherwise, method=key;
        end
        ix=string(T.Method)==string(method);
        if any(ix)
            T.PreprocessSeconds(ix)=tm.PreprocessSeconds;
            T.SolverSeconds(ix)=tm.SolverSeconds;
            T.PostprocessSeconds(ix)=tm.PostprocessSeconds;
            T.EvaluationSeconds(ix)=tm.EvaluationSeconds;
            T.RuntimeSeconds(ix)=tm.RuntimeSeconds;
            if ismember(key,{'StandardGWO','PSO'})
                T.SearchSeconds(ix)=tm.SolverSeconds;
            end
            if isfield(diag,'NumStarts') && isfield(diag.NumStarts,key)
                T.NumStarts(ix)=diag.NumStarts.(key);
            end
        end
    end
end

% Ablation methods use the same solver + postprocess + evaluation boundary.
if isfield(res,'ablationDiagnostics')
    diag=res.ablationDiagnostics;keys=fieldnames(diag.Timing);
    for ii=1:numel(keys)
        key=keys{ii};tm=diag.Timing.(key);
        switch key
            case 'GWO_RES', method='GWO-RES';
            case 'GWO_MCP', method='GWO-MCP';
            case 'DA_GWO_MCP', method='DA-GWO-MCP';
            otherwise, method=key;
        end
        ix=string(T.Method)==string(method);
        if any(ix)
            T.PreprocessSeconds(ix)=tm.PreprocessSeconds;
            T.SolverSeconds(ix)=tm.SolverSeconds;
            T.PostprocessSeconds(ix)=tm.PostprocessSeconds;
            T.EvaluationSeconds(ix)=tm.EvaluationSeconds;
            T.RuntimeSeconds(ix)=tm.RuntimeSeconds;
            T.SearchSeconds(ix)=tm.SolverSeconds;
            T.NumStarts(ix)=diag.NumStarts.(key);
        end
    end
end

% Proposed method: distinguish raw S1/S2 output from full S1/S2 + one S3.
if isfield(res,'search')
    sd=res.search;
    ix=string(T.Method)=="MCP-DAGWO-raw";
    T.PreprocessSeconds(ix)=sd.PreprocessSeconds;
    T.SolverSeconds(ix)=sd.SolverSeconds;
    T.PostprocessSeconds(ix)=sd.RawPostprocessSeconds;
    T.EvaluationSeconds(ix)=sd.EvaluationSecondsRaw;
    T.RuntimeSeconds(ix)=sd.rawMethodSeconds;
    T.SearchSeconds(ix)=sd.SolverSeconds;
    T.NumStarts(ix)=sd.numStarts;

    ix=string(T.Method)=="MCP-DAGWO";
    T.PreprocessSeconds(ix)=sd.PreprocessSeconds;
    T.SolverSeconds(ix)=sd.SolverSeconds;
    T.PostprocessSeconds(ix)=sd.PostprocessSeconds;
    T.EvaluationSeconds(ix)=sd.EvaluationSecondsFull;
    T.RuntimeSeconds(ix)=sd.totalMethodSeconds;
    T.SearchSeconds(ix)=sd.SolverSeconds;
    T.RefinementSeconds(ix)=sd.RefinementSeconds;
    T.NumStarts(ix)=sd.numStarts;
end

% LSR methods are conditional policy increments after a shared winning
% optimizer result. They are deliberately NOT presented as standalone
% end-to-end runtimes.
if isfield(res,'lsrPolicies') && isfield(res.lsrPolicies,'Timing')
    keys=fieldnames(res.lsrPolicies.Timing);
    for ii=1:numel(keys)
        key=keys{ii};tm=res.lsrPolicies.Timing.(key);
        method=key;
        ix=string(T.Method)==string(method);
        if any(ix)
            T.PolicyIncrementalSeconds(ix)=tm.PolicyIncrementalSeconds;
            T.EvaluationSeconds(ix)=tm.EvaluationSeconds;
            T.TimingScope(ix)="incremental_policy_only";
        end
    end
end

endToEnd = T.TimingScope=="end_to_end_algorithm";
timingComponents = T.PreprocessSeconds + T.SolverSeconds + T.PostprocessSeconds;
assert(all(isfinite(T.RuntimeSeconds(endToEnd))) && ...
    all(isfinite(timingComponents(endToEnd))) && ...
    all(abs(T.RuntimeSeconds(endToEnd)-timingComponents(endToEnd)) <= ...
        1e-8*max(1,abs(T.RuntimeSeconds(endToEnd)))), ...
    'Inconsistent end-to-end timing components.');
assert(all(isfinite(T.Precision))&&all(isfinite(T.MSE))&&all(isfinite(T.RelRes)), ...
    'Invalid performance metrics.');
end

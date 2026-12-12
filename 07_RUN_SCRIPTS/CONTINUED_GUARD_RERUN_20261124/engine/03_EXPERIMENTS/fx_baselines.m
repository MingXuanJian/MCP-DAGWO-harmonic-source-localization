function [baseline,diagnostics]=fx_baselines(cd,cfg,opt,quick)
%FX_BASELINES Per-method timing with a common boundary:
% algorithm-specific solver + support/refit postprocessing; metric evaluation
% is timed separately and excluded from RuntimeSeconds.
model=cd.model;A=model.A;y=model.y;
baseline=struct();diagnostics=struct();timing=struct();runtime=struct();startsByMethod=struct();

% Deterministic numerical solvers
t=tic;qLS=solve_min_norm_ls(A,y);solver=toc(t);
[baseline.LS,pt]=fx_eval_output('LS',qLS,cd,cfg,opt);
timing.LS=make_timing(solver,pt);runtime.LS=solver+pt.PostprocessSeconds;

t=tic;q=solve_ridge(A,y,1e-4);solver=toc(t);
[baseline.Ridge,pt]=fx_eval_output('Ridge',q,cd,cfg,opt);
timing.Ridge=make_timing(solver,pt);runtime.Ridge=solver+pt.PostprocessSeconds;

% Rank-aware OMP or explicit NN-SP adapter
sparseMethod='OMP';
t=tic;[q,ompInfo,sparseMethodUsed]=solve_sparse_baseline(A,y,min(10,model.dim),sparseMethod);
solver=toc(t);
if strcmp(sparseMethodUsed,'OMP'), methodName='OMP'; else, methodName='NN-SP'; end
[baseline.OMP,pt]=fx_eval_output(methodName,q,cd,cfg,opt);
timing.OMP=make_timing(solver,pt);runtime.OMP=solver+pt.PostprocessSeconds;
diagnostics.SparseBaseline=struct('requested',sparseMethod,'used',sparseMethodUsed, ...
    'solverInfo',ompInfo);

t=tic;q=solve_fista_nonnegative_lasso(A,y,.020,600);solver=toc(t);
[baseline.LASSO,pt]=fx_eval_output('FISTA-LASSO',q,cd,cfg,opt);
timing.LASSO=make_timing(solver,pt);runtime.LASSO=solver+pt.PostprocessSeconds;

t=tic;q=solve_fista_nonnegative_elastic_net(A,y,.015,1e-3,600);solver=toc(t);
[baseline.ElasticNet,pt]=fx_eval_output('Elastic-Net',q,cd,cfg,opt);
timing.ElasticNet=make_timing(solver,pt);runtime.ElasticNet=solver+pt.PostprocessSeconds;

% Metaheuristics: aggregate all independent starts, then time winner refit.
lb=zeros(1,model.dim);ub=opt.Imax*model.scaleVec(:)';
fobj=@(q)mcp_hsl_objective_physical(q,model,opt);
if quick,starts=1;else,starts=opt.RunTimes;end
algorithms={'StandardGWO','PSO'};seeds=[2000 3000];
for a=1:2
    bestScore=inf;bestPos=[];traces=cell(starts,1);solverSeconds=0;
    for r=1:starts
        rng(seeds(a)+r,'twister');runClock=tic;
        if a==1
            [score,pos,curve]=Standard_GWO(opt.nPop,opt.MaxIter,lb,ub,model.dim,fobj);
        else
            [score,pos,curve]=PSO_MCP(opt.nPop,opt.MaxIter,lb,ub,model.dim,fobj);
        end
        runSeconds=toc(runClock);solverSeconds=solverSeconds+runSeconds;
        traces{r}=struct('seed',seeds(a)+r,'score',score,'pos',pos, ...
            'curve',curve,'seconds',runSeconds);
        if score<bestScore,bestScore=score;bestPos=pos;end
    end
    if a==1,n='GWO-MCP';key='StandardGWO';else,n='PSO-MCP';key='PSO';end
    [baseline.(key),pt]=fx_eval_output(n,bestPos,cd,cfg,opt);
    timing.(key)=make_timing(solverSeconds,pt);
    runtime.(key)=solverSeconds+pt.PostprocessSeconds;
    startsByMethod.(key)=starts;
    diagnostics.(key)=struct('score',bestScore,'starts',{traces},'numStarts',starts);
end
diagnostics.Timing=timing;
diagnostics.RuntimeSeconds=runtime;
diagnostics.NumStarts=startsByMethod;
end

function t=make_timing(solver,pt)
t=struct('PreprocessSeconds',0,'SolverSeconds',solver, ...
    'PostprocessSeconds',pt.PostprocessSeconds, ...
    'EvaluationSeconds',pt.EvaluationSeconds, ...
    'RuntimeSeconds',solver+pt.PostprocessSeconds);
end

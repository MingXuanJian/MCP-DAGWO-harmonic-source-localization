function [ab,diagnostics]=fx_ablation_baselines(cd,cfg,opt,quick)
%FX_ABLATION_BASELINES original GWO-RES / GWO-MCP / legacy DA-GWO-MCP.
% DA-GWO-MCP is the original DA_GWO variant, NOT isolated V5-S1-only.
model=cd.model;lb=zeros(1,model.dim);ub=opt.Imax*model.scaleVec(:)';
objectiveRes=@(q)residual_hsl_objective_physical(q,model,opt);
objectiveMCP=@(q)mcp_hsl_objective_physical(q,model,opt);
if quick,starts=1;else,starts=opt.RunTimes;end
specs={'GWO_RES','GWO-RES',51000; ...
    'GWO_MCP','GWO-MCP',52000; ...
    'DA_GWO_MCP','DA-GWO-MCP',53000};
ab=struct();diagnostics=struct();diagnostics.Timing=struct();
diagnostics.RuntimeSeconds=struct();diagnostics.NumStarts=struct();
for k=1:size(specs,1)
    best=inf;pos=[];solverSeconds=0;trace=cell(starts,1);
    for rr=1:starts
        rng(specs{k,3}+rr,'twister');t=tic;
        if k==1
            [val,loc]=Standard_GWO(opt.nPop,opt.MaxIter,lb,ub,model.dim,objectiveRes);
        elseif k==2
            [val,loc]=Standard_GWO(opt.nPop,opt.MaxIter,lb,ub,model.dim,objectiveMCP);
        else
            [val,loc]=DA_GWO(opt.nPop,opt.MaxIter,lb,ub,model.dim,objectiveMCP,opt);
        end
        sec=toc(t);solverSeconds=solverSeconds+sec;
        trace{rr}=struct('score',val,'position',loc,'seconds',sec,'seed',specs{k,3}+rr);
        if val<best,best=val;pos=loc;end
    end
    [ab.(specs{k,1}),pt]=fx_eval_output(specs{k,2},pos,cd,cfg,opt);
    key=specs{k,1};
    diagnostics.Timing.(key)=struct('PreprocessSeconds',0, ...
        'SolverSeconds',solverSeconds,'PostprocessSeconds',pt.PostprocessSeconds, ...
        'EvaluationSeconds',pt.EvaluationSeconds, ...
        'RuntimeSeconds',solverSeconds+pt.PostprocessSeconds);
    diagnostics.RuntimeSeconds.(key)=solverSeconds+pt.PostprocessSeconds;
    diagnostics.NumStarts.(key)=starts;
    diagnostics.(key)=struct('score',best,'starts',{trace},'numStarts',starts);
end
end

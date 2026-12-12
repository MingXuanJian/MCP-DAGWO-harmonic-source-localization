function results=pub_proposed_only(cfg,opt)
% Faithful original MCP_DAGWO.m + original LSR; skips baselines for sweeps.
if strcmpi(cfg.network,'IEEE123')
    cfg=pub_prepare_case123(cfg);caseData=pub_build_case123(cfg);
else
    cfg=prepare_case_config(cfg);caseData=build_hsl_case(cfg);
end
model=caseData.model;Z_meas=caseData.Z_meas;U_meas=caseData.U_meas;
I_true=caseData.I_true;
lb=zeros(1,model.dim);ub=opt.Imax*model.scaleVec(:)';
fobj=@(q)mcp_hsl_objective_physical(q,model,opt);
repair=@(q,it,MaxIt)mcp_prox_repair_physical(q,model,opt,it,MaxIt);
q_ls=solve_min_norm_ls(model.A,model.y);
seeds=[zeros(1,model.dim);max(q_ls(:)',0)];
bestScore=inf;bestPos=[];bestCurve=[];allRuns=cell(opt.RunTimes,1);
for r=1:opt.RunTimes
    rng(4000+r,'twister');
    [score,pos,curve,info]=MCP_DAGWO(opt.nPop,opt.MaxIter,lb,ub,model.dim,fobj,repair,seeds,opt);
    allRuns{r}=struct('score',score,'pos',pos,'curve',curve,'info',info);
    if score<bestScore,bestScore=score;bestPos=pos;bestCurve=curve;end
end
raw=postprocess_and_evaluate('MCP-DAGWO-raw',bestPos,model,Z_meas,U_meas,I_true,cfg,opt);
full=postprocess_and_evaluate_refined('MCP-DAGWO',bestPos,model,Z_meas,U_meas,I_true,cfg,opt,caseData.line_data);
results=struct('cfg',cfg,'opt',opt,'caseData',caseData,'model',model, ...
    'Z_meas',Z_meas,'U_meas',U_meas,'I_true',I_true,'MCP_DAGWO_raw',raw, ...
    'MCP_DAGWO',full,'allRuns',{allRuns},'bestCurve',bestCurve);
end

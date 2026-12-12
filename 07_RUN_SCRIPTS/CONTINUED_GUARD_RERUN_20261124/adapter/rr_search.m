function state=rr_search(cd,cfg,opt,c,ctx,net,rep,S1,S2,starts)
% Newly computed in THIS candidate batch; never loads old FORMAL search.
% Identical conditions across stages share exact input/option-verified runs.
    model=cd.model;
    file=fullfile(ctx.output,'_search',net,c.Key,sprintf('rep%03d_s%d%d.mat',rep,S1,S2));
    meta=struct('ReleaseHash',ctx.hash,'InputHash',rr_input_hash(cd),'Options',opt, ...
        'Condition',c.Key,'Rep',rep,'S1',logical(S1),'S2',logical(S2),'Starts',starts);
    if isfile(file)
        saved=load(file,'state');state=saved.state;
        assert(isequaln(state.meta,meta),'Candidate search checkpoint mismatch: %s',file);
    else
        state=struct('meta',meta,'allRuns',{{}},'complete',false,'file',file,'preprocessSeconds',0,'solverSeconds',0);
    end
    if state.complete,validateState();return;end
    pre=tic;lb=zeros(1,model.dim);ub=opt.Imax*model.scaleVec(:)';
    init=[lb;max(solve_min_norm_ls(model.A,model.y)',0)];
    fun=@(q)mcp_hsl_objective_physical(q,model,opt);
    state.preprocessSeconds=max(state.preprocessSeconds,toc(pre));
    for si=numel(state.allRuns)+1:starts
        rng(4000+si,'twister');clock=tic;
        [f,q,curve,info]=ma_search(opt.nPop,opt.MaxIter,lb,ub,model.dim,fun,init,model,opt,S1,S2);
        seconds=toc(clock);
        state.allRuns{si}=struct('seed',4000+si,'score',f,'pos',q,'curve',curve,'info',info,'seconds',seconds);
        state.solverSeconds=sum(cellfun(@(z)z.seconds,state.allRuns));
        rr_atomic(file,struct('state',state));
        fprintf('  %s %s rep%03d S1S2=%d%d start %02d/%02d objective=%.9g %.2fs\n',net,c.Key,rep,S1,S2,si,starts,f,seconds);
    end
    scores=cellfun(@(z)z.score,state.allRuns);[state.bestScore,state.bestRun]=min(scores);
    state.q=state.allRuns{state.bestRun}.pos(:)';state.bestCurve=state.allRuns{state.bestRun}.curve;
    state.complete=true;validateState();rr_atomic(file,struct('state',state));
    function validateState()
        assert(numel(state.allRuns)==starts);
        for k=1:starts
            z=state.allRuns{k};assert(z.seed==4000+k&&isfinite(z.score));
            assert(all(isfinite(z.pos))&&all(z.pos>=-1e-10)&&all(z.pos<=opt.Imax*model.scaleVec(:)'+1e-10));
            assert(numel(z.curve)==opt.MaxIter&&all(isfinite(z.curve)));
            assert(z.info.S1==logical(S1)&&z.info.S2==logical(S2));
        end
        [v,j]=min(cellfun(@(z)z.score,state.allRuns));
        assert(v==state.bestScore&&j==state.bestRun&&isequal(state.q,state.allRuns{j}.pos(:)'));
    end
end

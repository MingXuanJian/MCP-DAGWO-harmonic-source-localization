function [Sout,Iout,info]=mcp_v7_screened_refine(q,model,cfg,opt,lineData,Z,U,S0)
%MCP_V7_SCREENED_REFINE V5 SimpleGuard with adaptive REAL fit allocation.
%
% IMPORTANT: Same V5 anchor, V5 pool, ranking, swaps and acceptance guard.
% A cheap unconstrained real-current LS score LOWER bound screens proposals
% that mathematically cannot improve the current trial score. Near-singular
% bounds fall back to the original full NNLS fit. The VIRTUAL evaluation
% budget counts every first-time proposal, even when screened, thereby
% preserving the exact ordered candidate window of frozen V5 SimpleGuard.
% No data-dependent network switches, no additional GWO moves, no labels.
opt=mcp_v7_settings(opt,cfg);
S0=sort(unique(S0(:)'));
nodes=model.var_nodes(:)';K=cfg.K_known;N=cfg.node_num;
assert(numel(S0)==K && all(ismember(S0,nodes)),'Invalid initial Top-K support.');
assert(size(Z,1)==numel(U) && size(Z,2)==N,'Input matrix size mismatch.');
clock=tic;
refOpt=opt;refOpt.v2CandidateCap=opt.v5BaseCap;
[base,~]=mcp_v2_candidates(q,model,cfg,refOpt,lineData,S0,false);
[Sref,Iref,ai,log]=mcp_v5_anchor(base,S0,Z,U,cfg,opt);
actualFits=ai.fitCount;virtualFits=ai.fitCount;
cache=containers.Map('KeyType','char','ValueType','any');
screened=containers.Map('KeyType','char','ValueType','double');
everNodes=[];
for k=1:numel(log)
    key=skey(log(k).S);
    if ~isKey(cache,key),cache(key)=log(k);end
    everNodes=union(everNodes,log(k).S);
end
pool=base;poolEver=base;
bestS=Sref;bestI=Iref;bestScore=ai.finalScore;
swaps=0;refreshed=false;passCount=0;
nScreened=0;nBound=0;nUnstable=0;screenSec=0;
ctx=mcp_v7_residual_lb_setup(Z,U,nodes);
if virtualFits<opt.v5FitBudget
    [pool,~]=mcp_v5_pool(q,model,cfg,opt,lineData,Sref,base,Iref);
    poolEver=pool;
    for pass=1:opt.v5MaxPasses
        if virtualFits>=opt.v5FitBudget,break;end
        passCount=pass;
        startVirtual=virtualFits;
        moves=rankMoves(bestS,bestI,pool);
        trialS=bestS;trialI=bestI;trialScore=bestScore;
        for mi=1:size(moves,1)
            % Match original V5's new-proposal WINDOW, not only real solves.
            if virtualFits>=opt.v5FitBudget || ...
                virtualFits-startVirtual>=opt.v5FitsPerPass,break;end
            candidate=bestS;
            candidate(moves(mi,1))=moves(mi,2);
            candidate=sort(candidate);
            key=skey(candidate);
            if isKey(cache,key)
                z=cache(key);
            elseif isKey(screened,key)
                % Previously proven noncompetitive and incumbent only improves.
                assert(screened(key)>=trialScore-opt.v5ScoreTolerance-1e-12);
                continue;
            else
                virtualFits=virtualFits+1;
                doFit=true;
                if opt.v7EnableScreen
                    tScreen=tic;
                    [lower,stable]=mcp_v7_residual_lower_bound(ctx,candidate,opt);
                    screenSec=screenSec+toc(tScreen);
                    nBound=nBound+1;
                    if ~stable,nUnstable=nUnstable+1;end
                    if stable && lower>=trialScore-opt.v5ScoreTolerance
                        screened(key)=lower;
                        nScreened=nScreened+1;
                        doFit=false;
                    end
                end
                if ~doFit,continue;end
                I=mcp_v2_nnls_ridge(Z,U,candidate,N,opt);
                sc=norm(U(:)-Z*I)^2/(norm(U(:))^2+eps);
                if ~isfinite(sc),sc=realmax;end
                z=struct('S',candidate,'I',I,'score',sc);
                cache(key)=z;
                actualFits=actualFits+1;
                everNodes=union(everNodes,candidate);
            end
            if z.score<trialScore-opt.v5ScoreTolerance
                trialScore=z.score;trialS=z.S;trialI=z.I;
            end
        end
        if trialScore<bestScore-opt.v5ScoreTolerance
            bestS=trialS;bestI=trialI;bestScore=trialScore;
            swaps=swaps+1;
            if pass==1 && opt.v5RefreshOnce && virtualFits<opt.v5FitBudget
                [pool,~]=mcp_v5_pool(q,model,cfg,opt,lineData,bestS,base,bestI);
                poolEver=union(poolEver,pool);
                refreshed=true;
            end
        else
            break;
        end
    end
end
margin=ai.finalScore-bestScore;
guard=max([opt.v5GuardAbsolute,opt.v5GuardRelative*ai.finalScore,...
           opt.v5NoiseFraction*10^(-cfg.SNR_dB/10)]);
accept=(margin>guard);
if accept
    Sout=bestS;Iout=bestI;finalScore=bestScore;
else
    Sout=Sref;Iout=Iref;finalScore=ai.finalScore;
end
info=struct('mode',"BudgetScreen",'initialSupport',S0,...
    'referenceSupport',Sref,'referenceScore',ai.finalScore,...
    'referenceFits',ai.fitCount,'bestExploredScore',bestScore,...
    'scoreMargin',margin,'guardThreshold',guard,'accepted',accept,...
    'finalScore',finalScore,'poolCurrent',pool,'candidateEver',poolEver,...
    'evaluatedCandidateNodes',everNodes,'fitCount',actualFits,...
    'virtualFitCount',virtualFits,'screenedFitCount',nScreened,...
    'boundCheckCount',nBound,'unstableBoundCount',nUnstable,...
    'screeningSec',screenSec,'supportFitBudget',opt.v5FitBudget,...
    'swapCount',swaps,'passes',passCount,'refreshed',refreshed,...
    'refinementSec',toc(clock),'truthNotUsed',true,'globalCertified',false,...
    'selectionCriterion','frozen V5 normalized voltage residual + conservative LS screening',...
    'fitMethod','bounded nonnegative ridge (identical V5)',...
    'baseCapacity',numel(base),'screenEnabled',logical(opt.v7EnableScreen));
cacheKeys=keys(cache);
info.evaluatedSupportKeys=string(cacheKeys(:));
assert(actualFits<=virtualFits && virtualFits<=opt.v5FitBudget,'Virtual fit budget exceeded.');
assert(virtualFits-actualFits==nScreened,'Screening accounting mismatch.');
assert(numel(Sout)==K && all(ismember(Sout,nodes)));
assert(all(ismember(base,poolEver)),'Baseline candidates dropped.');
assert(finalScore<=ai.finalScore+1e-12,'Anchor residual increased.');

    function moves=rankMoves(S,I,candidates)
        outside=setdiff(candidates,S);
        if isempty(outside),moves=zeros(0,2);return;end
        A=model.A_raw;y=model.y(:);
        r=y-A*I(nodes);
        [~,idxi]=ismember(S,nodes);
        [~,idxj]=ismember(outside,nodes);
        aj=A(:,idxj);
        denom=sum(aj.^2,1)'+max(1e-12,opt.debiasRidgeAlpha);
        rows=zeros(K*numel(outside),4);p=0;
        for ii=1:K
            rminus=r+A(:,idxi(ii))*I(S(ii));
            proxy=norm(rminus)^2-(max(0,aj'*rminus).^2)./denom;
            for jj=1:numel(outside)
                p=p+1;
                rows(p,:)=[proxy(jj),ii,outside(jj),0];
            end
        end
        ranked=sortrows(rows(:,1:3),[1,2,3]);
        moves=ranked(:,2:3);
    end
end
function k=skey(S)
k=sprintf('%d_',sort(S(:)'));
end

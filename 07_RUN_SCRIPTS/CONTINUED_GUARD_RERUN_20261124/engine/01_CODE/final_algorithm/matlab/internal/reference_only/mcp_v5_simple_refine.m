function [Sout,Iout,info] = mcp_v5_simple_refine(q,model,cfg,opt,lineData,Z,U,S0,mode)
%MCP_V5_SIMPLE_REFINE Lightweight topology-aware local support refinement.
% Modes: 'Fixed14' (matched V2 reference), 'Simple' and 'SimpleGuard'.
% S1/S2 optimization is NEVER called here. S3 sees only q, Z, U and
% network topology, never true source labels or true current.
% All support scores use identical bounded NNLS/ridge refits.
    if nargin<9 || isempty(mode),mode='SimpleGuard';end
    mode=char(mode);
    assert(any(strcmpi(mode,{'Fixed14','Simple','SimpleGuard'})),'Invalid S3 mode.');
    opt=mcp_v5_settings(opt,cfg);
    S0=sort(unique(S0(:)'));
    nodes=model.var_nodes(:)';K=cfg.K_known;N=cfg.node_num;
    assert(numel(S0)==K && all(ismember(S0,nodes)),'Invalid Top-K support.');
    assert(size(Z,1)==numel(U) && size(Z,2)==N,'Invalid measured model.');
    clock=tic;
    refOpt=opt;refOpt.v2CandidateCap=opt.v5BaseCap;
    [base,~]=mcp_v2_candidates(q,model,cfg,refOpt,lineData,S0,false);
    [Sref,Iref,ai,log]=mcp_v5_anchor(base,S0,Z,U,cfg,opt);
    fitCount=ai.fitCount;
    cache=containers.Map('KeyType','char','ValueType','any');
    everNodes=[];
    for k=1:numel(log)
        key=skey(log(k).S);
        if ~isKey(cache,key),cache(key)=log(k);end
        everNodes=union(everNodes,log(k).S);
    end
    pool=base;poolEver=base;
    bestS=Sref;bestI=Iref;bestScore=ai.finalScore;
    swaps=0;refreshed=false;passCount=0;
    if ~strcmpi(mode,'Fixed14') && fitCount<opt.v5FitBudget
        [pool,~]=mcp_v5_pool(q,model,cfg,opt,lineData,Sref,base,Iref);
        poolEver=pool;
        for pass=1:opt.v5MaxPasses
            if fitCount>=opt.v5FitBudget,break;end
            passCount=pass;
            startCount=fitCount;
            moves=rankMoves(bestS,bestI,pool);
            trialS=bestS;trialI=bestI;trialScore=bestScore;
            for mi=1:size(moves,1)
                if fitCount>=opt.v5FitBudget || ...
                   fitCount-startCount>=opt.v5FitsPerPass,break;end
                candidate=bestS;
                candidate(moves(mi,1))=moves(mi,2);
                candidate=sort(candidate);
                key=skey(candidate);
                if isKey(cache,key)
                    z=cache(key);
                else
                    I=mcp_v2_nnls_ridge(Z,U,candidate,N,opt);
                    sc=norm(U(:)-Z*I)^2/(norm(U(:))^2+eps);
                    if ~isfinite(sc),sc=realmax;end
                    z=struct('S',candidate,'I',I,'score',sc);
                    cache(key)=z;
                    fitCount=fitCount+1;
                    everNodes=union(everNodes,candidate);
                end
                if z.score<trialScore-opt.v5ScoreTolerance
                    trialScore=z.score;trialS=z.S;trialI=z.I;
                end
            end
            if trialScore<bestScore-opt.v5ScoreTolerance
                bestS=trialS;bestI=trialI;bestScore=trialScore;
                swaps=swaps+1;
                if pass==1 && opt.v5RefreshOnce && fitCount<opt.v5FitBudget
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
    accept=(margin>opt.v5ScoreTolerance);
    if strcmpi(mode,'SimpleGuard'),accept=(margin>guard);end
    if strcmpi(mode,'Fixed14'),accept=false;end
    if accept
        Sout=bestS;Iout=bestI;finalScore=bestScore;
    else
        Sout=Sref;Iout=Iref;finalScore=ai.finalScore;
    end
    info=struct('mode',string(mode),'initialSupport',S0,...
        'referenceSupport',Sref,'referenceScore',ai.finalScore,...
        'referenceFits',ai.fitCount,'bestExploredScore',bestScore,...
        'scoreMargin',margin,'guardThreshold',guard,'accepted',accept,...
        'finalScore',finalScore,'poolCurrent',pool,'candidateEver',poolEver,...
        'evaluatedCandidateNodes',everNodes,'fitCount',fitCount,...
        'supportFitBudget',opt.v5FitBudget,'swapCount',swaps,...
        'passes',passCount,'refreshed',refreshed,'refinementSec',toc(clock),...
        'truthNotUsed',true,'globalCertified',false,...
        'selectionCriterion','normalized measured-voltage residual',...
        'fitMethod','bounded nonnegative ridge, shared');
    cacheKeys=keys(cache);
    info.evaluatedSupportKeys=string(cacheKeys(:));
    assert(fitCount<=opt.v5FitBudget,'S3 fit budget exceeded.');
    assert(numel(Sout)==K && all(ismember(Sout,nodes)));
    assert(all(ismember(base,poolEver)),'Baseline candidates lost.');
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

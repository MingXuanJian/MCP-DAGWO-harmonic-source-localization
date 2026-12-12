function R=sa_refine(q,allQ,model,cfg,opt,lineData,Z,U,settings)
% Development S3: projected swap ranking + bounded multi-path refinement.
% No network-name or source-label branches. Original S1/S2/search are intact.
% Every full-observation bounded refit, including seed refits, counts in the
% fixed support budget. QR/SVD projection and held-out refits separately log.
% Original Raw is a candidate, never deliberately degraded.
    if nargin<9,settings=struct();end
    budget=get('FitBudget',260);width=get('BeamWidth',3);nRounds=get('Rounds',6);
    perRemoval=get('ProposalsPerRemoval',4);seedCap=get('SeedCap',4);cvCap=get('CVShortlist',6);
    K=cfg.K_known;N=cfg.node_num;nodes=model.var_nodes(:)';A=model.A_raw;y=model.y(:);U=U(:);
    cache=containers.Map('KeyType','char','ValueType','double');
    supports=zeros(0,K);currents=zeros(N,0);scores=zeros(0,1);stage=zeros(0,1);
    projections=0;stageIndex=0;poolCapExpansions=0;maxPoolCap=opt.v5PoolCap;
    Sraw=topK(q);rawIdx=fit(Sraw);
    % Fixed ordered proposal seeds: Raw followed by the best original
    % continuous objectives. Seed capacity does not depend on labels.
    allQ=[q(:)';allQ];allScores=zeros(size(allQ,1),1);
    for i=1:size(allQ,1),allScores(i)=mcp_hsl_objective_physical(allQ(i,:),model,opt);end
    [~,ord]=sort(allScores,'ascend');ord=unique([1;ord(:)],'stable');
    for i=ord'
        if numel(scores)>=seedCap,break;end
        fit(topK(allQ(i,:)));
    end
    seedFits=numel(scores);[~,ranked]=sort(scores);beam=ranked(1:min(width,numel(ranked)));
    fixedOpt=opt;fixedOpt.v2CandidateCap=opt.v5BaseCap;
    [base,~]=mcp_v2_candidates(q,model,cfg,fixedOpt,lineData,Sraw,false);
    expanded=false(0,1);paths=cell(nRounds,1);
    for round=1:nRounds
        stageIndex=round;newBefore=numel(scores);
        for b=beam(:)'
            if numel(scores)>=budget,break;end
            S=supports(b,:);I=currents(:,b);
            % Original topology/residual pool capacity and all current support
            % nodes are retained, preserving topology's candidate role.
            % Multi-path seeds can differ from every base node. For large K,
            % retain the mandatory base+current support rather than fail the
            % original single-path pool assertion. This feasibility rule
            % uses only support cardinality, never network or source truth.
            poolOpt=opt;poolOpt.v5PoolCap=max(opt.v5PoolCap,numel(union(S,base)));
            poolCapExpansions=poolCapExpansions+(poolOpt.v5PoolCap>opt.v5PoolCap);
            maxPoolCap=max(maxPoolCap,poolOpt.v5PoolCap);
            [pool,~]=mcp_v5_pool(q,model,cfg,poolOpt,lineData,S,base,I);
            outside=setdiff(pool,S);
            proposals=zeros(0,K);proxyScores=zeros(0,1);
            for ii=1:K
                keep=S;keep(ii)=[];[~,ki]=ismember(keep,nodes);
                [~,ji]=ismember(outside,nodes);
                % Residualize candidate columns AND observation against the
                % retained K-1 support. This accounts for their collinearity.
                B=A(:,ki);Q=orth(B);projections=projections+1;
                ry=y-Q*(Q'*y);Aj=A(:,ji);V=Aj-Q*(Q'*Aj);
                den=sum(V.^2,1)';cor=V'*ry;
                amp=min(opt.Imax,max(0,cor./max(den,1e-20)));
                proxy=norm(ry)^2-2*amp.*cor+amp.^2.*den;
                order=sortrows([proxy,outside(:)],[1 2]);
                for jj=1:min(perRemoval,size(order,1))
                    proposals(end+1,:)=sort([keep order(jj,2)]); %#ok<AGROW>
                    proxyScores(end+1,1)=order(jj,1); %#ok<AGROW>
                end
            end
            [~,order]=sort(proxyScores,'ascend');
            for pi=order'
                if numel(scores)>=budget,break;end
                fit(proposals(pi,:));
            end
            if numel(expanded)<numel(scores),expanded(end+1:numel(scores),1)=false;end
            expanded(b)=true;
        end
        if numel(expanded)<numel(scores),expanded(end+1:numel(scores),1)=false;end
        rank=sortrows([scores,(1:numel(scores))'],[1 2]);
        available=rank(~expanded(rank(:,2)),2);
        beam=available(1:min(width,numel(available)));
        paths{round}=beam;
        if isempty(beam)||numel(scores)>=budget||numel(scores)==newBefore,break;end
    end
    [bestScore,best]=min(scores);
    % Residual ties at floating-point precision keep earliest (Raw first),
    % never prefer a source index because it matches an archived truth.
    tie=scores<=bestScore+32*eps(max(1,bestScore));best=find(tie,1);
    R=struct('residualSupport',supports(best,:),'residualCurrent',currents(:,best), ...
        'rawSupport',Sraw,'rawCurrent',currents(:,rawIdx),'fitCount',numel(scores), ...
        'budget',budget,'seedFits',seedFits,'projectionCount',projections, ...
        'supports',supports,'currents',currents,'scores',scores,'stages',stage, ...
        'beamHistory',{paths},'residualIndex',best,'truthUsed',false, ...
        'poolCapExpansions',poolCapExpansions,'maxPoolCap',maxPoolCap);
    % Sensor-level leave-one-out prediction rescoring is a separately
    % reported candidate. It is internal model selection, NOT held-out data.
    rank=sortrows([scores,(1:numel(scores))'],[1 2]);
    shortlist=unique([rawIdx;rank(1:min(cvCap,numel(scores)),2)],'stable');
    cv=zeros(numel(shortlist),1);cvFits=0;M=size(Z,1);
    computeCV=get('ComputeCV',true);
    for c=1:numel(shortlist)*double(computeCV)
        s=supports(shortlist(c),:);loss=0;
        for m=1:M
            train=true(M,1);train(m)=false;
            I=mcp_v2_nnls_ridge(Z(train,:),U(train),s,N,opt);cvFits=cvFits+1;
            loss=loss+abs(U(m)-Z(m,:)*I)^2;
        end
        cv(c)=loss/(norm(U)^2+eps);
    end
    if computeCV,[~,bestCV]=min(cv);cvIndex=shortlist(bestCV);else,cv(:)=NaN;cvIndex=best;end
    R.cvSupport=supports(cvIndex,:);R.cvCurrent=currents(:,cvIndex);
    R.cvIndex=cvIndex;R.cvScores=cv;R.cvShortlist=shortlist;R.cvFitCount=cvFits;
    assert(R.fitCount<=budget && all(R.residualCurrent>=0) && all(R.cvCurrent>=0));
    function s=topK(x)
        o=sortrows([-max(0,x(:))./model.scaleVec(:),nodes(:)],[1 2]);s=sort(o(1:K,2)');
    end
    function ix=fit(S)
        key=sprintf('%d_',sort(S));
        if isKey(cache,key),ix=cache(key);return;end
        assert(numel(scores)<budget);
        I=mcp_v2_nnls_ridge(Z,U,S,N,opt);sc=norm(U-Z*I)^2/(norm(U)^2+eps);
        supports(end+1,:)=S;currents(:,end+1)=I;scores(end+1,1)=sc;stage(end+1,1)=stageIndex;
        ix=numel(scores);cache(key)=ix;
    end
    function v=get(key,default)
        if isfield(settings,key),v=settings.(key);else,v=default;end
    end
end

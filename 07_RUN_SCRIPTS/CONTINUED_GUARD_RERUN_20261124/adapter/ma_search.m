function [Best_score,Best_pos,curve,info] = ma_search(N,MaxIt,lb,ub,dim,fobj,initSeeds,model,opt,S1,S2)
%MA_SEARCH Controlled S1/S2 ablation of the frozen V5 search.
% S1 on : fitness-dependent omega AND fixed-scale voltage-residual guidance.
% S1 off: omega=1 and no residual-guidance displacement.
% S2 on : ORIGINAL physical-current MCP-style shrinkage (including its
%         maxSupport truncation) AND explicit leader/historical-best reinsertion.
% S2 off: neither shrinkage/truncation nor explicit elite reinsertion.
%
% Common to all arms: physical MCP OBJECTIVE, initialization, nonlinear a
% schedule, DE/Cauchy operators, individual greedy acceptance, bounds,
% stagnation restart, and ordinary ranking to select the three GWO leaders.
% A historical-best archive is retained for the final output, stall test and
% common restart reference even with S2 off; it is NOT inserted into the
% population in that arm. This removes explicit reinsertion, not all forms
% of implicit elitism in a greedy population optimizer.
%
% With S1=S2=true, numeric operations and random draws follow the frozen
% MCP_DAGWO_V2 exactly. Diagnostics never draw random numbers. The frozen
% source and its options are not modified by this independent experiment.

    assert(isscalar(S1) && (S1==0 || S1==1),'S1 must be scalar 0/1.');
    assert(isscalar(S2) && (S2==0 || S2==1),'S2 must be scalar 0/1.');
    S1=logical(S1); S2=logical(S2);
    assert(opt.v2PhysicalGuidance && ~opt.v2ObjectiveProx && ...
        ~opt.v2EliteDiversity, ...
        'Expected frozen V5 S1 / ORIGINAL S2 options, not ProxElite.');
    N=max(5,round(N)); lb=lb(:)'; ub=ub(:)';
    assert(MaxIt>=1 && MaxIt==round(MaxIt),'MaxIt must be a positive integer.');

    adaptive=0; guided=0; shrinkCalls=0; eliteReinsertions=0;
    repairCalls=0; deSteps=0; cauchySteps=0; restartRows=0;
    X=initialize_population_dagwo(N,dim,lb,ub,initSeeds);
    initialPopulationHash=population_hash(X); % BEFORE any S2 repair.
    % Preserve the frozen all-on setup; tau is intentionally unused by the
    % original S2 branch, as v2ObjectiveProx is locked false above.
    normL = 2*opt.wResidual/(model.yEnergy+eps)*norm(model.A_raw,2)^2 + ...
            2*opt.wL2/max(1,model.dim);
    tau = opt.v2ProxStepFraction/max(normL,eps);
    tau = min(tau,0.99*opt.gammaMCP*dim/max(opt.wMCP,eps)); %#ok<NASGU>
    fvals=zeros(N,1); nEval=0;
    for i=1:N
        X(i,:)=repair_row(X(i,:),1);
        fvals(i)=fobj(X(i,:)); nEval=nEval+1;
    end
    [fvals,idx]=sort(fvals,'ascend'); X=X(idx,:);
    HistBest=X(1,:); HistBestScore=fvals(1);
    [Alpha,Beta,Delta,AlphaScore,BetaScore,DeltaScore]=leaders(X,fvals);
    curve=nan(MaxIt,1); stall=0; restarts=0;
    stallLimit=max(20,round(0.10*MaxIt));

    for it=1:MaxIt
        prog=it/MaxIt;
        a=2*(1-prog^2);
        fmin=min(fvals); favg=mean(fvals);
        Xnext=X; fnext=fvals;
        for i=1:N
            Xi=X(i,:);
            Xgwo=(gwo_leader_update(Xi,Alpha,a) + ...
                  gwo_leader_update(Xi,Beta,a) + ...
                  gwo_leader_update(Xi,Delta,a))/3;
            if S1
                if fvals(i)<=favg
                    omega=opt.omegaMin+(opt.omegaMax-opt.omegaMin)*(fvals(i)-fmin)/(favg-fmin+eps);
                else
                    omega=opt.omegaMax;
                end
                omega=max(opt.omegaMin,min(opt.omegaMax,omega));
                adaptive=adaptive+1;
            else
                omega=1;
            end
            xc=Xi+omega.*(Xgwo-Xi);

            if S1
                r=model.y-model.A*Xi(:);
                corr=(model.A'*r)';
                dir=corr/(max(abs(corr))+eps);
                nGuide=min(dim,max(2,2*opt.v2KnownK));
                [~,gIdx]=sort(abs(corr),'descend');
                mask=false(1,dim);mask(gIdx(1:nGuide))=true;
                xc=xc+opt.v2MoveScale*(1-prog).*(ub-lb).*dir.*mask;
                guided=guided+1;
            end
            % Independent stochastic operators, identical in every arm.
            if fvals(i)>favg && rand<0.35
                pair=randperm(N,2);
                step=X(pair(1),:)-X(pair(2),:);
                xc=xc+(0.10*(1-prog)+0.01).*rand(1,dim).*step;
                deSteps=deSteps+1;
            end
            if rand < (0.15*(1-prog)+0.03)
                cauchy=tan(pi*(rand(1,dim)-0.5));
                xc=xc+(0.02*(1-prog)+0.003).*cauchy.*(ub-lb);
                cauchySteps=cauchySteps+1;
            end
            xc=repair_row(BoundClampRow(xc,lb,ub),it);
            fc=fobj(xc);nEval=nEval+1;
            if fc<fvals(i)
                Xnext(i,:)=xc;fnext(i)=fc;
            end
        end
        if S2
            X=[Xnext;Alpha;Beta;Delta;HistBest];
            fvals=[fnext;AlphaScore;BetaScore;DeltaScore;HistBestScore];
            eliteReinsertions=eliteReinsertions+1;
        else
            X=Xnext; fvals=fnext;
        end
        [fvals,idx]=sort(fvals,'ascend');X=X(idx,:);
        X=X(1:N,:);fvals=fvals(1:N);
        if fvals(1)<HistBestScore-1e-12
            HistBestScore=fvals(1);HistBest=X(1,:);stall=0;
        else
            stall=stall+1;
        end
        [Alpha,Beta,Delta,AlphaScore,BetaScore,DeltaScore]=leaders(X,fvals);
        if stall>=stallLimit
            nRestart=max(1,round(0.2*N));
            for jj=N-nRestart+1:N
                if rand<0.5
                    xn=lb+rand(1,dim).*(ub-lb);
                else
                    xn=HistBest+0.10*tan(pi*(rand(1,dim)-0.5)).*(ub-lb);
                end
                X(jj,:)=repair_row(BoundClampRow(xn,lb,ub),it);
                fvals(jj)=fobj(X(jj,:));nEval=nEval+1;
                restartRows=restartRows+1;
            end
            [fvals,idx]=sort(fvals,'ascend');X=X(idx,:);
            if fvals(1)<HistBestScore
                HistBestScore=fvals(1);HistBest=X(1,:);
            end
            [Alpha,Beta,Delta,AlphaScore,BetaScore,DeltaScore]=leaders(X,fvals);
            stall=0;restarts=restarts+1;
        end
        curve(it)=HistBestScore;
    end
    Best_score=HistBestScore;Best_pos=HistBest;
    info=struct('S1',S1,'S2',S2,'evalCount',nEval, ...
        'restarts',restarts,'restartRows',restartRows, ...
        'adaptiveWeightSteps',adaptive,'guidedSteps',guided, ...
        'shrinkCalls',shrinkCalls,'eliteReinsertions',eliteReinsertions, ...
        'eliteRowsAdded',4*eliteReinsertions,'repairCalls',repairCalls, ...
        'deSteps',deSteps,'cauchySteps',cauchySteps, ...
        'initialPopulationHash',initialPopulationHash, ...
        'finalDistinctSupports',distinct_support_count(X));
    assert(adaptive==double(S1)*N*MaxIt && guided==adaptive);
    assert(shrinkCalls==double(S2)*repairCalls);
    assert(eliteReinsertions==double(S2)*MaxIt);
    assert(nEval==N+N*MaxIt+restartRows);

    function x=repair_row(x,iter)
        repairCalls=repairCalls+1;
        if S2
            x=mcp_prox_repair_physical(x,model,opt,iter,MaxIt);
            shrinkCalls=shrinkCalls+1;
        end
        x=BoundClampRow(x,lb,ub);
    end

    function [al,be,de,sa,sb,sd]=leaders(P,fitness)
        % Normal ranked alpha/beta/delta selection is a common GWO step;
        % the experimental elite-diversity branch is locked off above.
        al=P(1,:); be=P(2,:); de=P(3,:);
        sa=fitness(1); sb=fitness(2); sd=fitness(3);
    end

    function s=topk_support(x)
        physical=max(0,x(:)./model.scaleVec(:));
        [~,o]=sort(physical,'descend');
        s=sort(o(1:min(numel(o),opt.v2KnownK)));
    end

    function k=distinct_support_count(P)
        keys=cell(size(P,1),1);
        for aa=1:size(P,1)
            keys{aa}=mat2str(topk_support(P(aa,:)));
        end
        k=numel(unique(keys));
    end
end

function sig=population_hash(X)
% Deterministic diagnostic only; consumes no random values.
    md=java.security.MessageDigest.getInstance('SHA-256');
    md.update(typecast(uint64(size(X)),'uint8'));
    md.update(typecast(X(:),'uint8'));
    raw=typecast(md.digest(),'uint8');
    sig=lower(reshape(dec2hex(raw,2)',1,[]));
end

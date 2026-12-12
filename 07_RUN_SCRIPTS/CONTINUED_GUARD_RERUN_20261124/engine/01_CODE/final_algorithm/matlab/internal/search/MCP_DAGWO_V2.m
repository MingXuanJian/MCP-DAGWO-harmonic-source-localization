function [Best_score,Best_pos,curve,info] = MCP_DAGWO_V2(N,MaxIt,lb,ub,dim,fobj,initSeeds,model,opt)
% V2 experimental branch. Keeps original source/optimizer untouched.
% S1: fitness-dependent GWO motion + bounded physical residual guidance.
% S2: objective-aligned physical MCP proximal step + support-diverse leaders.
% S3 is applied externally by mcp_v2_candidates/mcp_v2_lsr.
    N=max(5,round(N)); lb=lb(:)'; ub=ub(:)';
    X=initialize_population_dagwo(N,dim,lb,ub,initSeeds);
    normL = 2*opt.wResidual/(model.yEnergy+eps)*norm(model.A_raw,2)^2 + ...
            2*opt.wL2/max(1,model.dim);
    tau = opt.v2ProxStepFraction/max(normL,eps);
    tau = min(tau,0.99*opt.gammaMCP*dim/max(opt.wMCP,eps));
    fvals=zeros(N,1); nEval=0;
    for i=1:N
        X(i,:)=repair_row(X(i,:),1);
        fvals(i)=fobj(X(i,:)); nEval=nEval+1;
    end
    [fvals,idx]=sort(fvals,'ascend'); X=X(idx,:);
    HistBest=X(1,:); HistBestScore=fvals(1);
    [Alpha,Beta,Delta,AlphaScore,BetaScore,DeltaScore]=leaders(X,fvals);
    curve=nan(MaxIt,1); stall=0; restarts=0; guided=0;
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
            if fvals(i)<=favg
                omega=opt.omegaMin+(opt.omegaMax-opt.omegaMin)*(fvals(i)-fmin)/(favg-fmin+eps);
            else
                omega=opt.omegaMax;
            end
            omega=max(opt.omegaMin,min(opt.omegaMax,omega));
            xc=Xi+omega.*(Xgwo-Xi);

            if opt.v2PhysicalGuidance
                r=model.y-model.A*Xi(:);
                corr=(model.A'*r)';
                dir=corr/(max(abs(corr))+eps);
                nGuide=min(dim,max(2,2*opt.v2KnownK));
                [~,gIdx]=sort(abs(corr),'descend');
                mask=false(1,dim);mask(gIdx(1:nGuide))=true;
                % Only measurement-driven entries are changed; no true labels.
                xc=xc+opt.v2MoveScale*(1-prog).*(ub-lb).*dir.*mask;
                guided=guided+1;
            end
            % Same stochastic operators as original MCP_DAGWO.
            if fvals(i)>favg && rand<0.35
                pair=randperm(N,2);
                step=X(pair(1),:)-X(pair(2),:);
                xc=xc+(0.10*(1-prog)+0.01).*rand(1,dim).*step;
            end
            if rand < (0.15*(1-prog)+0.03)
                cauchy=tan(pi*(rand(1,dim)-0.5));
                xc=xc+(0.02*(1-prog)+0.003).*cauchy.*(ub-lb);
            end
            xc=repair_row(BoundClampRow(xc,lb,ub),it);
            fc=fobj(xc);nEval=nEval+1;
            if fc<fvals(i)
                Xnext(i,:)=xc;fnext(i)=fc;
            end
        end
        X=[Xnext;Alpha;Beta;Delta;HistBest];
        fvals=[fnext;AlphaScore;BetaScore;DeltaScore;HistBestScore];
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
    info.evalCount=nEval;info.restarts=restarts;info.guidedSteps=guided;
    info.finalDistinctSupports=distinct_support_count(X);

    function x=repair_row(x,iter)
        if opt.v2ObjectiveProx
            x=mcp_v2_prox_repair(x,model,opt,tau);
        else
            x=mcp_prox_repair_physical(x,model,opt,iter,MaxIt);
        end
        x=BoundClampRow(x,lb,ub);
    end

    function [al,be,de,sa,sb,sd]=leaders(P,fitness)
        al=P(1,:); chosen=1;
        if opt.v2EliteDiversity
            bestS=topk_support(al);
            for kk=2:size(P,1)
                if fitness(kk)>fitness(1)*(1+opt.v2EliteSlack)+1e-12
                    continue;
                end
                sp=topk_support(P(kk,:));
                good=true;
                for hh=chosen
                    sq=topk_support(P(hh,:));
                    jd=1-numel(intersect(sp,sq))/max(1,numel(union(sp,sq)));
                    if jd<opt.v2MinJaccard, good=false;break;end
                end
                if good
                    chosen(end+1)=kk; %#ok<AGROW>
                    if numel(chosen)>=3,break;end
                end
            end
        end
        for kk=2:size(P,1)
            if numel(chosen)>=3,break;end
            if ~ismember(kk,chosen),chosen(end+1)=kk;end %#ok<AGROW>
        end
        be=P(chosen(2),:);de=P(chosen(3),:);
        sa=fitness(chosen(1));sb=fitness(chosen(2));sd=fitness(chosen(3));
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

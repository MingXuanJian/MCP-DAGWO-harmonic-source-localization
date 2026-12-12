function [x,info] = solve_omp_nonnegative(A,y,Kmax)
%SOLVE_OMP_NONNEGATIVE Rank-increment OMP with nonnegative active-set refit.
% At each step, select the highest-correlation atom that increases the
% numerical rank of the active dictionary. This prevents dependent columns
% from entering the support. Coefficients are refit by NNLS.
    A=double(A); y=double(y(:));
    [m,n]=size(A);
    Kmax=max(1,min([round(Kmax),n,m]));
    colNorm=sqrt(sum(A.^2,1));
    An=A./max(colNorm,eps);
    support=zeros(1,0); residual=y; x=zeros(n,1);
    rankHistory=zeros(Kmax,1); residualHistory=zeros(Kmax,1);
    selectedCorr=zeros(Kmax,1); rejectedDependent=zeros(Kmax,1);
    solverUsed='projected-gradient-NNLS';
    for k=1:Kmax
        score=abs(An'*residual);
        if ~isempty(support), score(support)=-inf; end
        [~,order]=sort(score,'descend');
        currentRank=rank(A(:,support));
        jbest=0; nRejected=0;
        for jj=1:numel(order)
            candidate=order(jj);
            if ~isfinite(score(candidate)) || score(candidate)<=eps(max(1,norm(y)))
                break;
            end
            trialRank=rank([A(:,support),A(:,candidate)]);
            if trialRank>currentRank
                jbest=candidate; break;
            else
                nRejected=nRejected+1;
            end
        end
        rejectedDependent(k)=nRejected;
        if jbest==0, break; end
        support(end+1)=jbest; %#ok<AGROW>
        AS=A(:,support);
        rankHistory(k)=rank(AS);
        selectedCorr(k)=score(jbest);
        [coef,solverUsed]=local_nnls(AS,y);
        residual=y-AS*coef;
        residualHistory(k)=norm(residual)/(norm(y)+eps);
        if residualHistory(k)<1e-6, break; end
    end
    if ~isempty(support)
        [coef,solverUsed]=local_nnls(A(:,support),y);
        x(support)=coef;
    end
    residualFinal=y-A*x;
    activeRank=rank(A(:,support));
    info=struct('support',support,'selectedCount',numel(support), ...
        'activeRank',activeRank,'activeColumns',numel(support), ...
        'rankDeficient',activeRank<numel(support), ...
        'relativeResidual',norm(residualFinal)/(norm(y)+eps), ...
        'rankHistory',rankHistory(1:numel(support)), ...
        'residualHistory',residualHistory(1:numel(support)), ...
        'selectedCorrelation',selectedCorr(1:numel(support)), ...
        'rejectedDependentCount',sum(rejectedDependent), ...
        'rejectedDependentByStep',rejectedDependent(1:max(1,numel(support))), ...
        'coefficientSolver',solverUsed);
end

function [x,solverName]=local_nnls(B,y)
    if exist('lsqnonneg','file')==2
        try
            x=lsqnonneg(B,y);
            solverName='lsqnonneg';
            return;
        catch
        end
    end
    [~,n]=size(B); x=zeros(n,1);
    H=B'*B; g=B'*y;
    L=max(eig((H+H')/2));
    if ~isfinite(L)||L<=eps, solverName='projected-gradient-NNLS'; return; end
    step=1/L; z=x; t=1;
    maxIter=3000; tol=1e-10;
    for it=1:maxIter
        xn=max(0,z-step*(H*z-g));
        if norm(xn-x)<=tol*(1+norm(x)), x=xn; break; end
        tn=(1+sqrt(1+4*t*t))/2;
        z=xn+((t-1)/tn)*(xn-x);
        x=xn; t=tn;
    end
    solverName='projected-gradient-NNLS';
end

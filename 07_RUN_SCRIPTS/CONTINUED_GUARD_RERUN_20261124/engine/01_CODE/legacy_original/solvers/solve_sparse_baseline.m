function [x,info,methodUsed]=solve_sparse_baseline(A,y,K,method)
%SOLVE_SPARSE_BASELINE Interchangeable sparse baseline adapter.
% method='OMP' uses rank-aware NNLS-OMP. method='NN-SP' selects the
% nonnegative Subspace Pursuit replacement without changing caller interface.
if nargin<4||isempty(method), method='OMP'; end
switch upper(strrep(char(method),'_','-'))
    case 'OMP'
        [x,info]=solve_omp_nonnegative(A,y,K);
        methodUsed='OMP';
    case {'NN-SP','NNSP','SUBSPACE-PURSUIT'}
        [x,info]=local_nn_sp(A,y,K);
        methodUsed='NN-SP';
    otherwise
        error('Unknown sparse baseline method: %s',char(method));
end
end

function [x,info]=local_nn_sp(A,y,K)
[m,n]=size(A); K=max(1,min([round(K),n,m]));
norms=sqrt(sum(A.^2,1)); An=A./max(norms,eps);
[~,ord]=sort(abs(An'*y),'descend'); S=ord(1:K);
best=inf; bestX=zeros(n,1); history=zeros(30,1);
for it=1:30
    [c,solver]=nnls_local(A(:,S),y);
    [~,ordC]=sort(c,'descend'); S=S(ordC(1:min(K,numel(ordC))));
    r=y-A(:,S)*c(ordC(1:numel(S)));
    score=norm(r);
    if score<best
        best=score; bestX=zeros(n,1); bestX(S)=c(ordC(1:numel(S)));
    else
        break;
    end
    history(it)=score;
    corr=abs(An'*r); corr(S)=-inf;
    [~,add]=sort(corr,'descend'); add=add(1:min(K,numel(add)));
    C=unique([S(:);add(:)])';
    [cc,solver]=nnls_local(A(:,C),y);
    [~,keep]=sort(cc,'descend'); S=C(keep(1:min(K,numel(keep))));
end
x=bestX;
info=struct('support',find(x>0)','selectedCount',nnz(x), ...
    'activeRank',rank(A(:,x>0)),'activeColumns',nnz(x), ...
    'rankDeficient',rank(A(:,x>0))<nnz(x), ...
    'relativeResidual',norm(y-A*x)/(norm(y)+eps), ...
    'residualHistory',history(history>0),'coefficientSolver',solver, ...
    'iterations',it);
end

function [x,solver]=nnls_local(B,y)
if exist('lsqnonneg','file')==2
    try, x=lsqnonneg(B,y); solver='lsqnonneg'; return; catch, end
end
H=B'*B; g=B'*y; x=zeros(size(B,2),1);
L=max(eig((H+H')/2)); if ~isfinite(L)||L<=eps, solver='projected-gradient-NNLS'; return; end
z=x;t=1;
for k=1:3000
    xn=max(0,z-(H*z-g)/L);
    if norm(xn-x)<=1e-10*(1+norm(x)),x=xn;break;end
    tn=(1+sqrt(1+4*t*t))/2;z=xn+((t-1)/tn)*(xn-x);x=xn;t=tn;
end
solver='projected-gradient-NNLS';
end

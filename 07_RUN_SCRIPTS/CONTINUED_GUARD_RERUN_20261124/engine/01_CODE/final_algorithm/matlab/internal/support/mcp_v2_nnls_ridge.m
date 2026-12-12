function [I_full,kkt] = mcp_v2_nnls_ridge(Z,U,S,nodeN,opt)
% Bound-constrained physical current-domain ridge refit, 0 <= I <= Imax.
% Small-support active-set BVLS, no Optimization Toolbox required.
% min_x 0.5||A*x-b||^2 + 0.5*alpha||x||^2 subject to 0<=x<=Imax.
    I_full=zeros(nodeN,1);
    S=sort(unique(S(:)'));
    if isempty(S),kkt=0;return;end
    As=[real(Z(:,S));imag(Z(:,S))];
    y=[real(U(:));imag(U(:))];
    K=numel(S);
    H0=As'*As;
    alpha=opt.debiasRidgeAlpha*trace(H0)/max(1,K);
    if ~isfinite(alpha)||alpha<=0,alpha=opt.debiasRidgeAlpha;end
    H=H0+alpha*eye(K);
    b=As'*y;
    upper=opt.Imax;
    assert(upper>0,'Imax must be positive.');
    x=zeros(K,1);
    status=-ones(K,1);  % -1 lower, 0 free, +1 upper
    grad=H*x-b;
    tol=1e-10*max(1,norm(b,inf));
    maxIt=max(100,60*K);
    for iter=1:maxIt
        active=(status~=0);free=~active;
        if any(free)
            
z = x;

% When no variables are fixed at their bounds,
% the right-hand side is simply b(free).
rhs = b(free);

if any(active)
    rhs = rhs - H(free,active)*x(active);
end

zfree = H(free,free)\rhs;

assert(numel(zfree)==nnz(free) && all(isfinite(zfree(:))), ...
    'mcp_v2_nnls_ridge:InvalidFreeSolve', ...
    'Invalid free-variable refit output.');

z(free) = zfree(:);

df = z-x;

            t=1;hit=0;
            freeIdx=find(free);
            for u=freeIdx(:)'
                if df(u)<0 && z(u)<0
                    tt=-x(u)/df(u);
                elseif df(u)>0 && z(u)>upper
                    tt=(upper-x(u))/df(u);
                else
                    continue;
                end
                if tt<t
                    t=tt;hit=u;
                end
            end
            if hit~=0
                x=min(upper,max(0,x+t*df));
                if x(hit)<=tol,status(hit)=-1;x(hit)=0;
                else,status(hit)=1;x(hit)=upper;end
                continue;
            end
            x=min(upper,max(0,z));
            status(free & x<=tol)=-1;
            status(free & x>=upper-tol)=1;
        end
        grad=H*x-b;
        viol=zeros(K,1);
        viol(status==-1)=max(0,-grad(status==-1));
        viol(status==1)=max(0,grad(status==1));
        [worst,j]=max(viol);
        if worst<=tol
            break;
        end
        status(j)=0;
    end
    I_full(S)=x;
    grad=H*x-b;
    kktEntries=abs(grad(status==0));
    kktEntries=[kktEntries;max(0,-grad(status==-1));max(0,grad(status==1))];
    if isempty(kktEntries),kktEntries=0;end
    kkt=max(kktEntries)/max(1,norm(b,inf));
    if kkt>1e-5
        warning('mcp_v2_nnls_ridge:KKT','BVLS KKT residual %.3g for support %s',kkt,mat2str(S));
    end
end

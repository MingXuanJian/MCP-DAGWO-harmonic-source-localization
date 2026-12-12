function [pool,prior] = mcp_v5_pool(q,model,cfg,opt,lineData,seed,base,Icurrent)
%MCP_V5_POOL One-shot or one optional refresh. No labels enter this function.
% Preserve matched-Fixed14 base, seed, and current support. Rank remaining
% nodes using raw-current magnitude, refitted voltage residual, topology.
    nodes=model.var_nodes(:)';n=numel(nodes);
    seed=sort(unique(seed(:)'));base=sort(unique(base(:)'));
    protected=sort(unique([base(:);seed(:)]'));
    cap=min(n,round(opt.v5PoolCap));
    assert(numel(protected)<=cap,'Protected nodes exceed S3 pool capacity.');
    r=model.y(:)-model.A_raw*Icurrent(nodes);
    A=model.A_raw;
    cn=max(sqrt(sum(A.^2,1))',1e-12);
    corr=max(0,A'*r./(cn*max(norm(r),1e-12)));
    corr=min(corr,1);
    original=q_to_full_current(q,model);
    amp=max(0,abs(original(nodes)));
    amp=amp(:)/(max(amp)+eps);
    topo=zeros(n,1);
    visited=seed;
    frontier=seed;
    for dd=1:round(opt.v5NeighborDepth)
        near=[];
        for nd=frontier(:)'
            near=[near graph_neighbors(nd,lineData)]; %#ok<AGROW>
        end
        near=setdiff(unique(near),visited);
        topo(ismember(nodes,near))=1/(dd+1);
        visited=union(visited,near);frontier=near;
        if isempty(frontier),break;end
    end
    topo(ismember(nodes,seed))=1;
    prior=.25*amp+.55*corr+.20*topo;
    order=sortrows([-prior,nodes(:)],[1,2]);
    pool=protected;
    for jj=1:size(order,1)
        if numel(pool)>=cap,break;end
        nd=order(jj,2);
        if ~ismember(nd,pool),pool(end+1)=nd;end %#ok<AGROW>
    end
    pool=sort(unique(pool));
    assert(numel(pool)<=cap && all(ismember(protected,pool)));
end

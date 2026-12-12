function [cand,details] = mcp_v2_candidates(q,model,cfg,opt,lineData,initialSupport,useElectrical)
% Fixed-cap, label-free candidate ranking.
% useElectrical=false: matched-cap amplitude+residual+topology reference.
% useElectrical=true:  add measurement-response coherence with initial support.
    nodes=model.var_nodes(:)'; n=numel(nodes);
    init=sort(unique(initialSupport(:)'));
    if ~all(ismember(init,nodes)),error('Initial support contains invalid node.');end
    cap=max(cfg.K_known,round(opt.v2CandidateCap));
    cap=min(cap,numel(nodes));
    I=q_to_full_current(q,model);mag=max(0,abs(I(nodes)));
    amp=mag(:)/(max(mag)+eps);
    r=model.y-model.A*q(:);
    A=model.A_raw;
    An=A./max(sqrt(sum(A.^2,1)),eps);
    corr=max(0,An'*r/(norm(r)+eps));
    idx=find(ismember(nodes,init));
    if isempty(idx),sim=zeros(n,1);else,sim=max(abs(An'*An(:,idx)),[],2);end
    % Topological proximity to the Top-K seed (not to ground-truth sources).
    topo=zeros(n,1);
    for k=1:n
        d=graph_distance(nodes(k),init,lineData,opt.refineNeighborDepth);
        if d<=opt.refineNeighborDepth
            topo(k)=1/(1+d);
        end
    end
    if useElectrical
        values=0.40*amp+0.28*corr+0.12*topo+0.20*sim;
    else
        values=0.60*amp+0.30*corr+0.10*topo;
    end
    values(ismember(nodes,init))=inf;
    rank=sortrows([-values(:),nodes(:)],[1,2]);
    cand=init;
    for k=1:size(rank,1)
        if numel(cand)>=cap,break;end
        id=rank(k,2);
        if ~ismember(id,cand),cand(end+1)=id;end %#ok<AGROW>
    end
    cand=sort(unique(cand));
    details.capacity=cap;details.actualCount=numel(cand);
    details.maxCoherence=max(sim);details.usedElectrical=logical(useElectrical);
end

function dist=graph_distance(src,targets,edges,maxDepth)
    if ismember(src,targets),dist=0;return;end
    checked=src;frontier=src;
    dist=inf;
    for depth=1:maxDepth
        next=[];
        for node=frontier(:)'
            next=[next graph_neighbors(node,edges)]; %#ok<AGROW>
        end
        next=setdiff(unique(next),checked);
        if any(ismember(next,targets)),dist=depth;return;end
        checked=union(checked,next);frontier=next;
        if isempty(frontier),break;end
    end
end

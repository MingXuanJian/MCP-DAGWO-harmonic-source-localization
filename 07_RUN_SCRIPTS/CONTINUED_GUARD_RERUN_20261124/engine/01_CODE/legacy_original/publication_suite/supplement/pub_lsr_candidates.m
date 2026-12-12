function candidates=pub_lsr_candidates(initialSupport,Ipre,model,lineData,cfg,opt,policy)
% Fixed-size candidate screening, without using true source labels.
% All policies contain the same original Top-K; only extra candidates differ.
if strcmpi(cfg.network,'IEEE123'),cap=42;else,cap=21;end
cap=min(cap,numel(model.var_nodes));
valid=model.var_nodes(:)';initialSupport=intersect(initialSupport(:)',valid,'stable');
mag=abs(Ipre(:));
[~,ampOrd]=sort(mag,'descend');ampOrd=intersect(ampOrd(:)',valid,'stable');
res=model.y-model.A*(model.scaleVec(:).*Ipre(model.var_nodes));
cor=zeros(cfg.node_num,1);
if norm(res)>eps
    for j=1:numel(model.var_nodes)
        a=model.A(:,j);idx=model.var_nodes(j);
        cor(idx)=abs(a'*res)/(norm(a)*norm(res)+eps);
    end
end
% Topological distance to an initial seed (0/1/2 hops, not truth-based).
G=graph(lineData(:,1),lineData(:,2),[],cfg.node_num);
D=distances(G,initialSupport,valid);hops=min(D,[],1);
ampRank=zeros(1,cfg.node_num);ampRank(ampOrd)=linspace(1,0,numel(ampOrd));
score=ampRank(valid);
switch lower(policy)
    case 'amplitude'
        % Top-K amplitudes alone.
    case 'amp_topology'
        score=score+0.70*exp(-hops);
    case 'amp_topology_correlation'
        score=score+0.70*exp(-hops)+0.40*cor(valid)';
    otherwise,error('Unknown LSR policy');
end
[~,o]=sortrows([-score(:) valid(:)],[1 2]);
ordered=valid(o);
ordered=setdiff(ordered,initialSupport,'stable');
candidates=sort([initialSupport ordered(1:cap-numel(initialSupport))]);
assert(numel(candidates)==cap,'Candidate size not equal across policies');
end

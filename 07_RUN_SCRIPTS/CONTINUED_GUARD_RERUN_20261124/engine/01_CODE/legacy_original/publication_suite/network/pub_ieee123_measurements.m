function meas=pub_ieee123_measurements(M)
% Nested, deterministic topology-covering measurements; no true-source labels.
meta=pub_ieee123_meta();n=meta.nodeCount;
assert(M>=1 && M<=numel(meta.eligibleBusIndices),'Invalid number of IEEE123 measurements');
G=graph(meta.lineData(:,1),meta.lineData(:,2),[],n);
remaining=meta.eligibleBusIndices(:);chosen=zeros(M,1);centers=1;
for i=1:M
    D=distances(G,centers,remaining);
    [~,where]=max(min(D,[],1));
    chosen(i)=remaining(where);
    centers(end+1)=chosen(i); %#ok<AGROW>
    remaining(where)=[];
end
meas=sort(chosen(:)');
end

function [cfg,opt] = pub_ieee123_preset(M)
% Build settings without changing the original default_config.m.
if nargin<1,M=55;end
meta=pub_ieee123_meta();
[cfg,opt]=default_config('IEEE69');
cfg.network='IEEE123';cfg.networkName='IEEE123';cfg.node_num=meta.nodeCount;
cfg.fixed_nodes=1;cfg.h=5;cfg.source_current=1+0j;cfg.SNR_dB=40;
G=graph(meta.lineData(:,1),meta.lineData(:,2),[],meta.nodeCount);
% Source buses: predeclared deterministic topological spread, not selected
% by looking at algorithm output or test noise.
sourceCandidates=meta.eligibleBusIndices(:)';
selected=1;
while numel(selected)<11
    D=distances(G,selected,sourceCandidates);
    mind=min(D,[],1); mind(ismember(sourceCandidates,selected))=-inf;
    [~,idx]=max(mind);
    selected(end+1)=sourceCandidates(idx); %#ok<AGROW>
end
cfg.sourcePool=selected(2:end);
cfg.source_nodes=sort(cfg.sourcePool(1:5));cfg.K_known=numel(cfg.source_nodes);
cfg.meas_nodes=pub_ieee123_measurements(M);
cfg.measurementCountList=[35 45 55 65];
opt.refineTopCandidateCount=18;
opt.refineMaxCandidates=42;
opt.refineNeighborDepth=2;
opt.refineBeamCandidateLimit=55;
opt.nPop=110;opt.MaxIter=750;
end

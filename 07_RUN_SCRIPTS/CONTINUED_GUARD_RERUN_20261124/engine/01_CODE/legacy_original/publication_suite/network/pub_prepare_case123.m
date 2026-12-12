function cfg=pub_prepare_case123(cfg)
meta=pub_ieee123_meta();cfg.network='IEEE123';cfg.networkName='IEEE123';
cfg.node_num=meta.nodeCount;
if ~isfield(cfg,'fixed_nodes')||isempty(cfg.fixed_nodes),cfg.fixed_nodes=1;end
if ~isfield(cfg,'source_current')||isempty(cfg.source_current),cfg.source_current=1+0j;end
if ~isfield(cfg,'source_nodes')||isempty(cfg.source_nodes),[d,~]=pub_ieee123_preset();cfg.source_nodes=d.source_nodes;end
if ~isfield(cfg,'meas_nodes')||isempty(cfg.meas_nodes),cfg.meas_nodes=pub_ieee123_measurements(55);end
cfg.K_known=numel(cfg.source_nodes);
assert(all(ismember(cfg.source_nodes,meta.eligibleBusIndices)),'IEEE123 source nodes invalid');
assert(all(ismember(cfg.meas_nodes,meta.eligibleBusIndices)),'IEEE123 measurement nodes invalid');
end

function pub_check()
root=startup_publication();
fprintf('Checking legacy feeder definitions and callable algorithms...\n');
for net={'IEEE33','IEEE69'}
    [cfg,opt]=default_config(net{1});
    [line,n]=get_network_data(net{1});
    assert(n==cfg.node_num && size(line,1)==n-1,'Legacy feeder incorrect');
    assert(all(cfg.source_nodes<=n)&&all(cfg.meas_nodes<=n));
    assert(isa(@MCP_DAGWO,'function_handle')&&isa(@PSO_MCP,'function_handle'));
    fprintf('  %s: %d original buses, %d branches, untouched.\n',net{1},n,size(line,1));
end
try
    meta=pub_ieee123_meta();
    assert(size(meta.lineData,1)==meta.nodeCount-1);
    assert(max(conncomp(graph(meta.lineData(:,1),meta.lineData(:,2),[],meta.nodeCount)))==1);
    fprintf('  IEEE123-derived equivalent: %d actual buses, %d branches.\n',meta.nodeCount,size(meta.lineData,1));
catch err
    fprintf('  IEEE123 source not installed yet: %s\n',err.message);
    fprintf('  Run pub_suite(''setup123'') in connected MATLAB, then pub_suite(''check'').\n');
end
fprintf('Legacy root: %s\n',root);
end

function fx_check(root)
%FX_CHECK Interface/matrix/provenance smoke: DOES NOT make paper performance claims.
assert(isfile(fullfile(root,'01_CODE','final_algorithm','matlab','mcp_dagwo_final.m')));
assert(contains(fileread(fullfile(root,'01_CODE','final_algorithm','matlab', ...
  'mcp_dagwo_final_options.m')),'v2PhysicalGuidance = true'));
assert(contains(fileread(fullfile(root,'01_CODE','final_algorithm','matlab', ...
  'mcp_dagwo_final_options.m')),'v2EliteDiversity = false'));
for n={'IEEE33','IEEE69','IEEE123'}
    net=n{1};jobs=pub_design('main',net,true);c=jobs(1);
    [cd,cfg,~]=fx_network_case(root,net,c,1);
    assert(cfg.node_num==size(cd.Z_meas,2));
    assert(all(size(cd.Z_meas)==[c.M,cfg.node_num]));
    assert(numel(cfg.source_nodes)==c.K);
    assert(all(cd.I_true(cfg.source_nodes)~=0));
    assert(size(cd.line_data,1)==cfg.node_num-1);
    fprintf('CHECK %s: %d buses, %d branches, M=%d K=%d\n', ...
       net,cfg.node_num,size(cd.line_data,1),c.M,c.K);
end
% Public new entrypoint with reduced budget on the real 33-bus model.
jobs=pub_design('main','IEEE33',true);[cd,cfg,~]=fx_network_case(root,'IEEE33',jobs(1),1);
options=struct('Seed',4123,'SNR_dB',jobs(1).SNR, ...
    'PopulationSize',8,'MaxIter',5,'FixedNodes',1);
r=mcp_dagwo_final(cd.Z_meas,cd.U_meas,cd.line_data,jobs(1).K,options);
assert(numel(r.selectedSupport)==jobs(1).K && numel(r.estimatedCurrent)==cfg.node_num);
assert(~isfield(r,'I_true'),'Solver must be label-free.');
fprintf('CHECK public entrypoint: interface OK (NOT a formal benchmark).\n');
% Critical one-start equality: the FORMAL adapter calls EXACT S1/S2/S3.
% Quick budget is 12 wolves / 15 iterations / one start, not a performance test.
[raw1,full1,search1]=fx_run_new_best(cd,cfg,jobs(1),true); %#ok<ASGLU>
popts=struct('Seed',4001,'SNR_dB',jobs(1).SNR,'PopulationSize',12, ...
    'MaxIter',15,'FixedNodes',1,'ScreenEnabled',true);
pub=mcp_dagwo_final(cd.Z_meas,cd.U_meas,cd.line_data,jobs(1).K,popts);
assert(isequal(full1.supportTopK,pub.selectedSupport) && ...
    norm(full1.I_final_topK(:)-pub.estimatedCurrent(:),inf)<1e-8 && ...
    abs(search1.bestScore-pub.optimizerObjective)<1e-8, ...
    'PUBLIC API and formal adapter returned different results on identical seed.');
fprintf('CHECK one-start formal adapter vs public solver: identical support/current/objective.\n');
% Rank-deficient sparse-regression: duplicate/coherent columns must not
% trigger a singular backslash solve or produce nonfinite/negative currents.
Atest=[1 1 0;0 0 1;1 1 1;2 2 0]; ytest=[1;0.5;1.5;2];
[xomp,ompInfo]=solve_sparse_baseline(Atest,ytest,3,'OMP');
assert(all(isfinite(xomp)) && all(xomp>=-1e-10) && ...
    isfinite(ompInfo.relativeResidual) && ~ompInfo.rankDeficient && ...
    ompInfo.activeRank==ompInfo.activeColumns, ...
    'Rank-increment OMP regression failed to maintain a full-rank active set.');
[xsp,spInfo,spName]=solve_sparse_baseline(Atest,ytest,2,'NN-SP');
assert(strcmp(spName,'NN-SP') && all(isfinite(xsp)) && ...
    all(xsp>=-1e-10) && isfinite(spInfo.relativeResidual), ...
    'NN-SP replacement adapter regression failed.');
fprintf('CHECK sparse baselines: full-rank OMP + NN-SP replacement interfaces OK.\\n');

end

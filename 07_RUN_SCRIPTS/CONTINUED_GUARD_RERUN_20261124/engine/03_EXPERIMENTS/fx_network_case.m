function [caseData,cfg,optLegacy]=fx_network_case(root,net,c,rep)
%FX_NETWORK_CASE Original simulation task; exactly one noise/input draw per job.
% Truth is constructed here for evaluation, NEVER passed into the final solver.
net=upper(char(net));
if strcmp(net,'IEEE123')
    D=load(fullfile(root,'02_NETWORK_DATA','IEEE123_Derived', ...
        'archived_equivalent_and_measurements.mat'));
    [cfg,optLegacy]=default_config('IEEE69');
    cfg.network='IEEE123';cfg.networkName='IEEE123';
    cfg.node_num=double(D.nodeCount);cfg.h=5;cfg.fixed_nodes=1;
    cfg.sourcePool=double(D.sourcePool(:)');
    cfg.source_nodes=double(D.sourceNodes(:)');
    cfg.source_current=1+0j;
    field=sprintf('measurementM%d',c.M);
    assert(isfield(D,field),'IEEE123 measurement set M=%d missing from archive.',c.M);
    v=D.(field);cfg.meas_nodes=double(v(:))';
    cfg.K_known=c.K;cfg.SNR_dB=c.SNR;
    optLegacy.nPop=110;optLegacy.MaxIter=750;
    line=double(D.lineData);
else
    [cfg,optLegacy]=pub_job_cfg(net,c,false);
    if strcmp(net,'IEEE33'),line=get_ieee33_data();else,line=get_ieee69_data();end
end
cfg.K_known=c.K;
assert(numel(cfg.source_nodes)==c.K,'Source count inconsistent with case configuration.');
optLegacy.doPlots=false;optLegacy.verbose=false;
optLegacy.lambdaMCP=c.Lambda;optLegacy.gammaMCP=c.Gamma;
optLegacy.proxLambda0=c.Lambda;
if abs(c.Lambda-.015)<1e-12,optLegacy.proxLambdaFinal=.003;
else,optLegacy.proxLambdaFinal=max(.005,.2*c.Lambda);end
seed=fx_input_seed(net,c.M,c.SNR,c.K,rep);
rng(seed,'twister');
if strcmp(net,'IEEE123')
    Zbus=form_zbus_harmonic(line,cfg.node_num,cfg.h);
    Itrue=zeros(cfg.node_num,1);Itrue(cfg.source_nodes)=cfg.source_current;
    B=build_selection_matrix(cfg.meas_nodes,cfg.node_num);
    Z=B*Zbus;cleanU=Z*Itrue;
    U=add_complex_awgn(cleanU,cfg.SNR_dB);
    model=build_real_nonnegative_model_normalized(Z,U,cfg.fixed_nodes);
    caseData=struct('cfg',cfg,'line_data',line,'Z_bus_h',Zbus,'I_true',Itrue, ...
        'B',B,'Z_meas',Z,'U_clean',cleanU,'U_meas',U,'model',model);
else
    caseData=build_hsl_case(cfg);cfg=caseData.cfg;
end
assert(size(caseData.Z_meas,1)==c.M && size(caseData.Z_meas,2)==cfg.node_num);
assert(all(caseData.I_true(cfg.source_nodes)==cfg.source_current));
end

function caseData=pub_build_case123(cfg)
cfg=pub_prepare_case123(cfg);
meta=pub_ieee123_meta();line_data=meta.lineData;
Z_bus_h=form_zbus_harmonic(line_data,cfg.node_num,cfg.h);
I_true=zeros(cfg.node_num,1);
I_true(cfg.source_nodes)=cfg.source_current;
B=build_selection_matrix(cfg.meas_nodes,cfg.node_num);
Z_meas=B*Z_bus_h;U_clean=Z_meas*I_true;
U_meas=add_complex_awgn(U_clean,cfg.SNR_dB);
model=build_real_nonnegative_model_normalized(Z_meas,U_meas,cfg.fixed_nodes);
caseData=struct('cfg',cfg,'line_data',line_data,'Z_bus_h',Z_bus_h, ...
    'I_true',I_true,'B',B,'Z_meas',Z_meas,'U_clean',U_clean,'U_meas',U_meas,'model',model);
end

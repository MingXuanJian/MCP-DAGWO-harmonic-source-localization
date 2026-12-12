function caseData = build_hsl_case(cfg)
%BUILD_HSL_CASE Build harmonic source localization case.
%
% Model:
%   U^(h) = Z^(h) I^(h) + noise
% The default real nonnegative model is aligned with 1+j0 A source injection.

    cfg = prepare_case_config(cfg);

    switch upper(cfg.network)
        case 'IEEE33'
            line_data = get_ieee33_data();
        case 'IEEE69'
            line_data = get_ieee69_data();
        otherwise
            error('Unsupported cfg.network: %s.', cfg.network);
    end

    Z_bus_h = form_zbus_harmonic(line_data, cfg.node_num, cfg.h);

    I_true = zeros(cfg.node_num,1);
    I_true(cfg.source_nodes) = cfg.source_current;

    B = build_selection_matrix(cfg.meas_nodes, cfg.node_num);
    Z_meas = B * Z_bus_h;

    U_clean = Z_meas * I_true;
    U_meas = add_complex_awgn(U_clean, cfg.SNR_dB);

    model = build_real_nonnegative_model_normalized(Z_meas, U_meas, cfg.fixed_nodes);

    caseData.cfg = cfg;
    caseData.line_data = line_data;
    caseData.Z_bus_h = Z_bus_h;
    caseData.I_true = I_true;
    caseData.B = B;
    caseData.Z_meas = Z_meas;
    caseData.U_clean = U_clean;
    caseData.U_meas = U_meas;
    caseData.model = model;
end

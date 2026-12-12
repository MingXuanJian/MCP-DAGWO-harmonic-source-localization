% Run all formal experiment scripts. This is time-consuming.
run_main_case;
run_ablation_experiment;          % IEEE33 difficult M=14 ablation
run_ablation_experiment_maincase; % optional main-case ablation
run_measurement_count_experiment;
run_snr_experiment;
run_source_count_experiment;
run_mcp_parameter_experiment;

% IEEE69 extension
run_main_case_ieee69;
run_main_case_ieee69_representative;
run_ablation_experiment_ieee69;
run_measurement_count_experiment_ieee69;
run_snr_experiment_ieee69;
run_ieee69_stress_experiment;

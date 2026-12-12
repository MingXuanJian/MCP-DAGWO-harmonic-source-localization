clear; clc; close all;
startup_project();

[cfg,opt] = default_config('IEEE69');
opt.doPlots = false;
opt.verbose = false;

% IEEE69 ablation uses a moderately difficult measurement setting.
cfg.meas_nodes = get_measurement_set(25,cfg.networkName);
cfg.SNR_dB = 40;

opt.RunTimes = 30;
nRep = 30;

Tall = table();
for rep = 1:nRep
    rng(60000 + rep, 'twister');
    fprintf('Ablation %s M=%d SNR=%g rep=%d/%d\n', cfg.network, numel(cfg.meas_nodes), cfg.SNR_dB, rep, nRep);
    results = run_ablation_case(cfg,opt);
    T = extract_summary_table(results, "Ablation-IEEE69-M25", sprintf('rep%d', rep));
    T.M = repmat(numel(cfg.meas_nodes),height(T),1);
    T.SNR_dB = repmat(cfg.SNR_dB,height(T),1);
    T.Rep = repmat(rep,height(T),1);
    Tall = [Tall; T]; %#ok<AGROW>
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
suffix = lower(cfg.network);
writetable(Tall, fullfile(outDir,sprintf('ablation_raw_%s_M25.csv',suffix)));
save(fullfile(outDir,sprintf('ablation_results_%s_M25.mat',suffix)),'Tall');
G = groupsummary(Tall, {'Network','Method','M','SNR_dB'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,sprintf('ablation_grouped_%s_M25.csv',suffix)));
disp(G);

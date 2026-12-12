clear; clc; close all;
startup_project();

[cfg,opt] = default_config('IEEE33');
opt.doPlots = false;
opt.verbose = false;

% Representative difficult ablation case for showing module contributions.
% The main M=20, SNR=40 case is often too easy; therefore we use M=14.
cfg.meas_nodes = get_measurement_set(14,cfg.networkName);
cfg.SNR_dB = 40;

% Formal paper setting: opt.RunTimes=30 and nRep=30.
opt.RunTimes = 30;
nRep = 30;

Tall = table();
for rep = 1:nRep
    rng(40000 + rep, 'twister');
    fprintf('Ablation %s M=%d SNR=%g rep=%d/%d\n', cfg.network, numel(cfg.meas_nodes), cfg.SNR_dB, rep, nRep);
    results = run_ablation_case(cfg,opt);
    T = extract_summary_table(results, "Ablation-M14", sprintf('rep%d', rep));
    T.M = repmat(numel(cfg.meas_nodes),height(T),1);
    T.SNR_dB = repmat(cfg.SNR_dB,height(T),1);
    T.Rep = repmat(rep,height(T),1);
    Tall = [Tall; T]; %#ok<AGROW>
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
suffix = lower(cfg.network);
writetable(Tall, fullfile(outDir,sprintf('ablation_raw_%s_M14.csv',suffix)));
save(fullfile(outDir,sprintf('ablation_results_%s_M14.mat',suffix)),'Tall');

G = groupsummary(Tall, {'Network','Method','M','SNR_dB'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,sprintf('ablation_grouped_%s_M14.csv',suffix)));
disp(G);

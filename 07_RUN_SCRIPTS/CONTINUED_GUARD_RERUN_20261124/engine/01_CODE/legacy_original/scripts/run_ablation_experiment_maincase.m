clear; clc; close all;
startup_project();

[cfg,opt] = default_config('IEEE33');
opt.doPlots = false;
opt.verbose = false;

% Main-case ablation: IEEE33, M=20, SNR=40.
opt.RunTimes = 30;
nRep = 30;

Tall = table();
for rep = 1:nRep
    rng(41000 + rep, 'twister');
    fprintf('Main-case ablation %s rep=%d/%d\n', cfg.network, rep, nRep);
    results = run_ablation_case(cfg,opt);
    T = extract_summary_table(results, "Ablation-Main", sprintf('rep%d', rep));
    T.M = repmat(numel(cfg.meas_nodes),height(T),1);
    T.SNR_dB = repmat(cfg.SNR_dB,height(T),1);
    T.Rep = repmat(rep,height(T),1);
    Tall = [Tall; T]; %#ok<AGROW>
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
suffix = lower(cfg.network);
writetable(Tall, fullfile(outDir,sprintf('ablation_raw_%s_main.csv',suffix)));
save(fullfile(outDir,sprintf('ablation_results_%s_main.mat',suffix)),'Tall');
G = groupsummary(Tall, {'Network','Method','M','SNR_dB'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,sprintf('ablation_grouped_%s_main.csv',suffix)));
disp(G);

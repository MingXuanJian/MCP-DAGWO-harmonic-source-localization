clear; clc; close all;
startup_project();

[cfg,opt] = default_config();
opt.doPlots = false;
opt.verbose = false;

% For formal experiments, consider opt.RunTimes=30 and nRep=30.
opt.RunTimes = 30;
nRep = 30;
snrList = [10 20 30 40 50 60];

Tall = table();
for s = 1:numel(snrList)
    cfg.SNR_dB = snrList(s);
    for rep = 1:nRep
        rng(10000 + 100*s + rep, 'twister');
        fprintf('SNR=%g dB, rep=%d/%d\n', cfg.SNR_dB, rep, nRep);
        results = run_one_case(cfg,opt);
        T = extract_summary_table(results, "SNR", sprintf('%gdB_rep%d', cfg.SNR_dB, rep));
        T.SNR_dB = repmat(cfg.SNR_dB,height(T),1);
        T.Rep = repmat(rep,height(T),1);
        Tall = [Tall; T]; %#ok<AGROW>
    end
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(Tall, fullfile(outDir,'snr_experiment_raw.csv'));
save(fullfile(outDir,'snr_experiment_results.mat'),'Tall');

% Compact method means.
G = groupsummary(Tall, {'Network','Method','SNR_dB'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,'snr_experiment_grouped.csv'));
disp(G);

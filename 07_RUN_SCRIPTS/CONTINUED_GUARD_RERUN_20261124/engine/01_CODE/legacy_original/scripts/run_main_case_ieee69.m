clear; clc; close all;
startup_project();

% IEEE69 statistical main case for the paper.
% This replaces the unstable single-run IEEE69 main case.
% The scenario is fixed, and results are reported as 30 repeated trials.

[cfg,opt] = default_config('IEEE69');
opt.doPlots = false;
opt.verbose = false;

% Formal statistics. For quick debugging, reduce these two values to 10.
opt.RunTimes = 30;
nRep = 30;

% Strong IEEE69 extension case: larger network, moderate noise, sufficient but still underdetermined measurements.
cfg.source_nodes = [18 27 45 58 65];
cfg.K_known = numel(cfg.source_nodes);
cfg.SNR_dB = 40;
cfg.meas_nodes = get_measurement_set(35, cfg.networkName);

Tall = table();
allResults = cell(nRep,1);

for rep = 1:nRep
    rng(690100 + rep, 'twister');
    fprintf('\n[IEEE69 main statistical case] rep=%d/%d | M=%d | SNR=%g dB | sources=%s\n', ...
        rep, nRep, numel(cfg.meas_nodes), cfg.SNR_dB, mat2str(cfg.source_nodes));

    results = run_one_case(cfg,opt);
    allResults{rep} = results;

    T = extract_summary_table(results, "IEEE69-Main", sprintf('M%d_SNR%d_rep%d', numel(cfg.meas_nodes), cfg.SNR_dB, rep));
    T.M = repmat(numel(cfg.meas_nodes),height(T),1);
    T.SNR_dB = repmat(cfg.SNR_dB,height(T),1);
    T.K = repmat(cfg.K_known,height(T),1);
    T.Rep = repmat(rep,height(T),1);
    Tall = [Tall; T]; %#ok<AGROW>
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end

writetable(Tall, fullfile(outDir,'ieee69_main_case_raw.csv'));
G = groupsummary(Tall, {'Network','Scenario','Method','M','SNR_dB','K'}, 'mean', {'TP','FP','FN','Precision','Recall','MSE','RelRes'});
writetable(G, fullfile(outDir,'ieee69_main_case_summary.csv'));
save(fullfile(outDir,'ieee69_main_case_results.mat'), 'cfg','opt','Tall','G','allResults');

disp(G);

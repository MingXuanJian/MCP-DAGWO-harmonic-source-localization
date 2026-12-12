clear; clc; close all;
startup_project();

[cfg,opt] = default_config('IEEE69');
opt.doPlots = false;
opt.verbose = false;

% Stress scenarios designed to test larger-scale sparse underdetermined cases.
% These are not literature-reproduction cases; they are scalability cases.
scenarioList = struct([]);
scenarioList(1).label = 'IEEE69_M25_SNR40'; scenarioList(1).M = 25; scenarioList(1).SNR = 40; scenarioList(1).sources = [18 27 45 58 65];
scenarioList(2).label = 'IEEE69_M20_SNR30'; scenarioList(2).M = 20; scenarioList(2).SNR = 30; scenarioList(2).sources = [18 27 45 58 65];
scenarioList(3).label = 'IEEE69_adjacent_M25_SNR40'; scenarioList(3).M = 25; scenarioList(3).SNR = 40; scenarioList(3).sources = [18 27 45 46 65];

opt.RunTimes = 30;
nRep = 20;

Tall = table();
for s = 1:numel(scenarioList)
    cfg.source_nodes = scenarioList(s).sources;
    cfg.K_known = numel(cfg.source_nodes);
    cfg.meas_nodes = get_measurement_set(scenarioList(s).M,cfg.networkName);
    cfg.SNR_dB = scenarioList(s).SNR;

    for rep = 1:nRep
        rng(70000 + 1000*s + rep, 'twister');
        fprintf('[IEEE69 stress] %s rep=%d/%d\n', scenarioList(s).label, rep, nRep);
        results = run_one_case(cfg,opt);
        T = extract_summary_table(results, "IEEE69-Stress", sprintf('%s_rep%d', scenarioList(s).label, rep));
        T.M = repmat(numel(cfg.meas_nodes),height(T),1);
        T.SNR_dB = repmat(cfg.SNR_dB,height(T),1);
        T.K = repmat(cfg.K_known,height(T),1);
        T.Rep = repmat(rep,height(T),1);
        Tall = [Tall; T]; %#ok<AGROW>
    end
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(Tall, fullfile(outDir,'ieee69_stress_raw.csv'));
save(fullfile(outDir,'ieee69_stress_results.mat'),'Tall');
G = groupsummary(Tall, {'Network','Scenario','Value','Method','M','SNR_dB','K'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,'ieee69_stress_grouped.csv'));
disp(G);

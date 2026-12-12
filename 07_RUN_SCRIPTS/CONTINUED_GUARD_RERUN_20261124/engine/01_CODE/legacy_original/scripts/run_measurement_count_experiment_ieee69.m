clear; clc; close all;
startup_project();

[cfg,opt] = default_config('IEEE69');
opt.doPlots = false;
opt.verbose = false;

opt.RunTimes = 30;
nRep = 30;
MList = cfg.measurementCountList;

Tall = table();
for m = 1:numel(MList)
    M = MList(m);
    cfg.meas_nodes = get_measurement_set(M,cfg.networkName);
    for rep = 1:nRep
        rng(62000 + 100*m + rep, 'twister');
        fprintf('[IEEE69] M=%d measuring nodes, rep=%d/%d\n', M, rep, nRep);
        results = run_one_case(cfg,opt);
        T = extract_summary_table(results, "MeasurementCount", sprintf('IEEE69_M%d_rep%d', M, rep));
        T.M = repmat(M,height(T),1);
        T.Rep = repmat(rep,height(T),1);
        Tall = [Tall; T]; %#ok<AGROW>
    end
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(Tall, fullfile(outDir,'ieee69_measurement_count_raw.csv'));
save(fullfile(outDir,'ieee69_measurement_count_results.mat'),'Tall');

G = groupsummary(Tall, {'Network','Method','M'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,'ieee69_measurement_count_grouped.csv'));
disp(G);

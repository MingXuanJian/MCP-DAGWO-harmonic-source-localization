clear; clc; close all;
startup_project();

[cfg,opt] = default_config();
opt.doPlots = false;
opt.verbose = false;

% For formal experiments, consider opt.RunTimes=30 and nRep=30.
opt.RunTimes = 30;
nRep = 30;
MList = cfg.measurementCountList;

Tall = table();
for m = 1:numel(MList)
    M = MList(m);
    cfg.meas_nodes = get_measurement_set(M,cfg.network);
    for rep = 1:nRep
        rng(20000 + 100*m + rep, 'twister');
        fprintf('M=%d measuring nodes, rep=%d/%d\n', M, rep, nRep);
        results = run_one_case(cfg,opt);
        T = extract_summary_table(results, "MeasurementCount", sprintf('M%d_rep%d', M, rep));
        T.M = repmat(M,height(T),1);
        T.Rep = repmat(rep,height(T),1);
        Tall = [Tall; T]; %#ok<AGROW>
    end
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(Tall, fullfile(outDir,'measurement_count_raw.csv'));
save(fullfile(outDir,'measurement_count_results.mat'),'Tall');

G = groupsummary(Tall, {'Network','Method','M'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,'measurement_count_grouped.csv'));
disp(G);

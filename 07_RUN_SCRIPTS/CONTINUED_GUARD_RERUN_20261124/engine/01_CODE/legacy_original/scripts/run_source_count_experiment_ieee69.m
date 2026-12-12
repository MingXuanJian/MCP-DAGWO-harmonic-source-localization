clear; clc; close all;
startup_project();

[cfg,opt] = default_config('IEEE69');
opt.doPlots = false;
opt.verbose = false;

% Optional IEEE69 source-count experiment. This is computationally heavier.
opt.RunTimes = 30;
nRep = 30;
sourcePool = get_source_pool(cfg.networkName);
KList = 1:min(10,numel(sourcePool));

Tall = table();
for kk = 1:numel(KList)
    K = KList(kk);
    cfg.source_nodes = sourcePool(1:K);
    cfg.K_known = K;
    for rep = 1:nRep
        rng(64000 + 100*kk + rep, 'twister');
        fprintf('[IEEE69] K=%d sources, rep=%d/%d\n', K, rep, nRep);
        results = run_one_case(cfg,opt);
        T = extract_summary_table(results, "SourceCount", sprintf('IEEE69_K%d_rep%d', K, rep));
        T.K = repmat(K,height(T),1);
        T.Rep = repmat(rep,height(T),1);
        Tall = [Tall; T]; %#ok<AGROW>
    end
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(Tall, fullfile(outDir,'ieee69_source_count_raw.csv'));
save(fullfile(outDir,'ieee69_source_count_results.mat'),'Tall');

G = groupsummary(Tall, {'Network','Method','K'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,'ieee69_source_count_grouped.csv'));
disp(G);

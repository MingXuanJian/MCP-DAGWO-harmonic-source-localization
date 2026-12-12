clear; clc; close all;
startup_project();

[cfg,opt] = default_config();
opt.doPlots = false;
opt.verbose = false;

% For formal experiments, consider opt.RunTimes=30 and nRep=30.
opt.RunTimes = 30;
nRep = 30;

% A deterministic source pool for source-count experiments.
sourcePool = get_source_pool(cfg.network);
KList = 1:min(10,numel(sourcePool));

Tall = table();
for kk = 1:numel(KList)
    K = KList(kk);
    cfg.source_nodes = sourcePool(1:K);
    cfg.K_known = K;
    for rep = 1:nRep
        rng(30000 + 100*kk + rep, 'twister');
        fprintf('K=%d sources, rep=%d/%d\n', K, rep, nRep);
        results = run_one_case(cfg,opt);
        T = extract_summary_table(results, "SourceCount", sprintf('K%d_rep%d', K, rep));
        T.K = repmat(K,height(T),1);
        T.Rep = repmat(rep,height(T),1);
        Tall = [Tall; T]; %#ok<AGROW>
    end
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(Tall, fullfile(outDir,'source_count_raw.csv'));
save(fullfile(outDir,'source_count_results.mat'),'Tall');

G = groupsummary(Tall, {'Network','Method','K'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,'source_count_grouped.csv'));
disp(G);

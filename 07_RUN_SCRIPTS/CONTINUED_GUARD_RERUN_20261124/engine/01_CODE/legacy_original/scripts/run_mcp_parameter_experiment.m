clear; clc; close all;
startup_project();

[cfg,opt] = default_config();
opt.doPlots = false;
opt.verbose = false;

% Parameter sensitivity for MCP regularization.
opt.RunTimes = 30;
nRep = 30;

lambdaList = [0.015 0.030 0.045 0.055 0.070 0.090];
gammaList  = [2.0 3.0 4.0];

Tall = table();
for il = 1:numel(lambdaList)
    for ig = 1:numel(gammaList)
        opt.lambdaMCP = lambdaList(il);
        opt.proxLambda0 = lambdaList(il);
        opt.proxLambdaFinal = max(0.005, 0.20 * lambdaList(il));
        opt.gammaMCP = gammaList(ig);

        for rep = 1:nRep
            rng(50000 + 1000*il + 100*ig + rep, 'twister');
            fprintf('lambda=%.4f, gamma=%.2f, rep=%d/%d\n', opt.lambdaMCP, opt.gammaMCP, rep, nRep);
            results = run_one_case(cfg,opt);
            T = extract_summary_table(results, "MCPParameter", ...
                sprintf('lambda%.4f_gamma%.2f_rep%d', opt.lambdaMCP, opt.gammaMCP, rep));
            T.lambdaMCP = repmat(opt.lambdaMCP,height(T),1);
            T.gammaMCP = repmat(opt.gammaMCP,height(T),1);
            T.Rep = repmat(rep,height(T),1);
            Tall = [Tall; T]; %#ok<AGROW>
        end
    end
end

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(Tall, fullfile(outDir,'mcp_parameter_raw.csv'));
save(fullfile(outDir,'mcp_parameter_results.mat'),'Tall');

G = groupsummary(Tall, {'Network','Method','lambdaMCP','gammaMCP'}, 'mean', {'TP','FP','FN','MSE','RelRes','Precision','Recall'});
writetable(G, fullfile(outDir,'mcp_parameter_grouped.csv'));
disp(G);

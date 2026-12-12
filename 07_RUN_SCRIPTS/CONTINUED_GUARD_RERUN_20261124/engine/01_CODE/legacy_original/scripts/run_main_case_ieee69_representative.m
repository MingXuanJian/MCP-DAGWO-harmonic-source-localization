clear; clc; close all;
startup_project();

% Generate a representative IEEE69 run from the statistical main case.
% It selects the repetition whose MCP-DAGWO MSE is closest to the mean MCP-DAGWO MSE.
% This avoids cherry-picking the best run while still providing a plot/table for the paper.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
outDir = fullfile(projectRoot,'results');
dataFile = fullfile(outDir,'ieee69_main_case_results.mat');

if ~exist(dataFile,'file')
    error('Please run run_main_case_ieee69 first to generate ieee69_main_case_results.mat.');
end

load(dataFile, 'Tall', 'allResults');

idxDag = strcmp(Tall.Method,'MCP-DAGWO');
dagRows = Tall(idxDag,:);
meanMSE = mean(dagRows.MSE);
[~,k] = min(abs(dagRows.MSE - meanMSE));
repSelected = dagRows.Rep(k);
results = allResults{repSelected};

fprintf('Representative IEEE69 run: rep=%d, MCP-DAGWO MSE=%.6e, mean MSE=%.6e\n', ...
    repSelected, dagRows.MSE(k), meanMSE);

T = extract_summary_table(results, "IEEE69-Representative", sprintf('rep%d',repSelected));
writetable(T, fullfile(outDir,'ieee69_representative_summary.csv'));
save(fullfile(outDir,'ieee69_representative_results.mat'), 'results','T','repSelected');

I_true = results.I_true;
I_est = results.MCP_DAGWO.I_final_topK;
figure('Name','IEEE69 representative harmonic current magnitude');
stem(1:numel(I_true),abs(I_true),'filled','LineWidth',1.4); hold on;
stem(1:numel(I_est),abs(I_est),'LineWidth',1.2);
grid on;
xlabel('Node'); ylabel('|I^{(h)}| / A');
legend('True','MCP-DAGWO estimated');
title(sprintf('IEEE69 representative run, rep=%d',repSelected));

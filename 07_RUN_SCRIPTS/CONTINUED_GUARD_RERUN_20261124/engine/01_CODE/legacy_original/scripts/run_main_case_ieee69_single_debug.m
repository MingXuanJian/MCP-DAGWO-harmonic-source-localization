clear; clc; close all;
startup_project();

% Debug-only single IEEE69 run. Do not use this as the paper's IEEE69 main table.

[cfg,opt] = default_config('IEEE69');
opt.RunTimes = 10;
opt.doPlots = true;
opt.verbose = true;

results = run_one_case(cfg,opt);
T = extract_summary_table(results, "DebugSingleCase", "IEEE69_single_debug");

outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(T, fullfile(outDir,'ieee69_single_debug_summary.csv'));
save(fullfile(outDir,'ieee69_single_debug_results.mat'), 'results','T');

disp(T);

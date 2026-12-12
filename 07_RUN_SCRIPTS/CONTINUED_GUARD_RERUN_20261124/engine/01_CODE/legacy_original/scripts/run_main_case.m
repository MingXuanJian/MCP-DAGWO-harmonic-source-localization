clear; clc; close all;
startup_project();

[cfg,opt] = default_config();
opt.RunTimes = 30;     % Formal paper setting. Debugging: use 10.
opt.doPlots = true;
opt.verbose = true;

results = run_one_case(cfg,opt);
T = extract_summary_table(results, "MainCase", "M20_SNR40_K5");

if ~exist(fullfile(fileparts(fileparts(mfilename('fullpath'))),'results'),'dir')
    mkdir(fullfile(fileparts(fileparts(mfilename('fullpath'))),'results'));
end
writetable(T, fullfile(fileparts(fileparts(mfilename('fullpath'))),'results','main_case_summary.csv'));
save(fullfile(fileparts(fileparts(mfilename('fullpath'))),'results','main_case_results.mat'), 'results','T');

disp(T);

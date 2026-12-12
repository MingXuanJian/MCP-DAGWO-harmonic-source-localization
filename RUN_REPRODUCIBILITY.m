function result = RUN_REPRODUCIBILITY(action, profile)
% Public wrapper around the byte-preserved frozen runner.
% New formal runs go to FORMAL_CANDIDATE; adopted FORMAL is never overwritten.
if nargin < 1, action = 'check'; end
if nargin < 2, profile = 'quick'; end
root = fileparts(mfilename('fullpath'));
frozen = fullfile(root,'07_RUN_SCRIPTS','CONTINUED_GUARD_RERUN_20261124');
oldpath = path;
cleanup = onCleanup(@()path(oldpath)); %#ok<NASGU>
addpath(frozen);
result = run_mcp_revision(action,profile);
end

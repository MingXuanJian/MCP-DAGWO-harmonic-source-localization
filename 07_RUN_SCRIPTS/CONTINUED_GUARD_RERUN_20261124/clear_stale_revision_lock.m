function clear_stale_revision_lock(profile)
% Only after user verifies no candidate batch is running in any MATLAB.
    if nargin<1,profile='formal';end
    here=fileparts(mfilename('fullpath'));old=path;cleanup=onCleanup(@()path(old)); %#ok<NASGU>
    addpath(fullfile(here,'adapter'));ctx=rr_context(profile);
    answer=input('Confirm no MATLAB process is running this candidate batch. Type STOPPED: ','s');
    assert(strcmp(answer,'STOPPED'),'Lock retained.');
    file=fullfile(ctx.output,'ACTIVE_RUN.lock');if isfile(file),delete(file);end
end

function result=run_mcp_revision(action,profile)
% One entry: run_mcp_revision('all','formal'). Resume with the same command.
% 'check' / 'smoke' / 'progress' / 'verify' / individual original stage names.
    if nargin<1,action='all';end
    if nargin<2,profile='formal';end
    action=lower(char(string(action)));profile=lower(char(string(profile)));
    if strcmp(action,'smoke'),profile='quick';end
    here=fileparts(mfilename('fullpath'));prior=path;oldrng=rng;
    cleanup=onCleanup(@()restore(prior,oldrng)); %#ok<NASGU>
    addpath(fullfile(here,'adapter'));ctx=rr_context(profile);result=ctx;
    fprintf('FROZEN CANDIDATE: %s\nOUTPUT: %s\n',ctx.hash,ctx.output);
    if strcmp(action,'check')
        jobs=rr_jobs(ctx);fprintf('Release/dependencies validated. %d stage-network jobs.\n',numel(jobs));
        rr_status(ctx,false);return;
    end
    if strcmp(action,'progress'),result=rr_status(ctx,false);return;end
    if strcmp(action,'verify')
        result=rr_status(ctx,true);rr_compare(ctx);return;
    end
    valid={'all','smoke','main','measurement','snr','ablation','parameter','lsr','sourcecount'};
    assert(ismember(action,valid),'Unknown action.');
    lockfile=fullfile(ctx.output,'ACTIVE_RUN.lock');
    f=java.io.File(lockfile);
    assert(f.createNewFile(),'A run lock exists. Do not start a second run in this batch. If MATLAB previously crashed, ensure it has stopped and run clear_stale_revision_lock.m.');
    unlock=onCleanup(@()releaseLock(lockfile)); %#ok<NASGU>
    logFile=fullfile(ctx.output,['run_' char(datetime('now','Format','yyyyMMdd_HHmmss')) '.log']);
    diary(logFile);dc=onCleanup(@()diary('off')); %#ok<NASGU>
    jobs=rr_jobs(ctx);
    for j=1:numel(jobs)
        if ~ismember(action,{'all','smoke'})&&~strcmp(action,jobs(j).stage),continue;end
        rr_stage(ctx,jobs(j));rr_status(ctx,false,false);
    end
    status=rr_status(ctx,true);rr_compare(ctx);
    if all(status.Complete)
        completed=struct('Complete',true,'ReleaseHash',ctx.hash,'Profile',profile,'Records',sum(status.Completed), ...
            'OriginalFORMALReplaced',false,'Time',char(datetime('now')));
        fid=fopen(fullfile(ctx.output,'completion.json'),'w');fprintf(fid,'%s',jsonencode(completed,PrettyPrint=true));fclose(fid);
        fprintf('ALL CANDIDATE EXPERIMENTS COMPLETE. Original FORMAL has not been replaced.\n');
    end
end
function restore(p,r),path(p);rng(r);end
function releaseLock(f),if isfile(f),delete(f);end,end

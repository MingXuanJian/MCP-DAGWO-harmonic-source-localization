function T=rr_status(ctx,verify,verbose)
    if nargin<2,verify=false;end
    if nargin<3,verbose=true;end
    jobs=rr_jobs(ctx);rows={};
    for j=1:numel(jobs)
        job=jobs(j);n=0;expected=numel(job.conditions)*job.reps;
        for k=1:numel(job.conditions)
            c=job.conditions(k);
            for rep=1:job.reps
                file=fullfile(job.folder,'records',sprintf('%s_rep%03d.mat',c.Key,rep));
                if isfile(file)
                    n=n+1;
                    if verify,d=load(file);rr_validate_record(d,ctx,c,rep,job.net,job.stage);end
                end
            end
        end
        rows{j}=struct('Stage',string(job.stage),'Network',string(job.net),'Expected',expected,'Completed',n, ...
            'Complete',n==expected,'SourceHash',string(ctx.hash));
    end
    T=struct2table(vertcat(rows{:}));writetable(T,fullfile(ctx.output,'progress.csv'));
    if verbose,disp(T(:,1:5));end
    fprintf('Candidate records: %d/%d; directory: %s\n',sum(T.Completed),sum(T.Expected),ctx.output);
end

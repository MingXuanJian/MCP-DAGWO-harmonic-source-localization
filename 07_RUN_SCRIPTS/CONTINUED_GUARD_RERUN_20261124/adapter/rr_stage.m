function rr_stage(ctx,job)
    rec=fullfile(job.folder,'records');if ~isfolder(rec),mkdir(rec);end
    for j=1:numel(job.conditions)
        c=job.conditions(j);
        for rep=1:job.reps
            file=fullfile(rec,sprintf('%s_rep%03d.mat',c.Key,rep));
            if isfile(file)
                saved=load(file);rr_validate_record(saved,ctx,c,rep,job.net,job.stage);continue;
            end
            fprintf('\n[%s/%s] condition %d/%d, rep %d/%d: %s\n',job.stage,job.net,j,numel(job.conditions),rep,job.reps,c.Key);
            clock=tic;
            try
                if strcmp(job.stage,'ablation')
                    [res,T,seed]=rr_ablation(ctx.engine,job.net,c,rep,strcmp(ctx.profile,'quick'),ctx);
                else
                    [res,T,seed]=rr_trial(ctx.engine,job.stage,job.net,c,rep,strcmp(ctx.profile,'quick'),ctx);
                end
                T=pub_clean_rows(T,job.net,c,rep);
                d=struct('res',res,'T',T,'c',c,'seed',seed,'elapsed',toc(clock), ...
                    'SourceHash',ctx.hash,'ProtocolTag','CG-RERUN-1.0','InputHash',rr_input_hash(res.caseData), ...
                    'rep',rep,'net',job.net,'stage',job.stage);
                rr_validate_record(d,ctx,c,rep,job.net,job.stage);rr_atomic(file,d);
            catch e
                err=fullfile(job.folder,'errors');if ~isfolder(err),mkdir(err);end
                f=fopen(fullfile(err,sprintf('%s_rep%03d.txt',c.Key,rep)),'w','n','UTF-8');
                if f>=0,fprintf(f,'%s\n',getReport(e,'extended','hyperlinks','off'));fclose(f);end
                rethrow(e);
            end
        end
    end
    rr_merge(job.folder,job.stage,job.net,job.conditions,job.reps,ctx.hash);
    fprintf('COMPLETE %s / %s\n',job.stage,job.net);
end

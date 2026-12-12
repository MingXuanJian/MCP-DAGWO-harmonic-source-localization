function C=rr_compare(ctx)
% Paired original/new comparison only for completed matching conditions.
% Does not replace old records or combine different method versions.
    jobs=rr_jobs(ctx);rows={};
    for j=1:numel(jobs)
        job=jobs(j);if ismember(job.stage,{'ablation','lsr'}),continue;end
        for k=1:numel(job.conditions)
            c=job.conditions(k);
            for rep=1:job.reps
                name=sprintf('%s_rep%03d.mat',c.Key,rep);
                new=fullfile(job.folder,'records',name);
                old=fullfile(ctx.project,'04_RESULTS','FORMAL',fx_stage_folder(job.stage),job.net,'records',name);
                if ~isfile(new)||~isfile(old),continue;end
                a=load(old,'T','res');b=load(new);rr_validate_record(b,ctx,c,rep,job.net,job.stage);
                assert(strcmp(rr_input_hash(a.res.caseData),b.InputHash),'Old/new inputs differ: %s',name);
                for method=["MCP-DAGWO-raw","MCP-DAGWO"]
                    x=a.T(a.T.Method==method,:);y=b.T(b.T.Method==method,:);assert(height(x)==1&&height(y)==1);
                    rows{end+1}=struct('Stage',string(job.stage),'Network',string(job.net),'Condition',string(c.Key), ...
                        'Rep',rep,'Method',method,'OriginalPrecision',x.Precision,'CandidatePrecision',y.Precision, ...
                        'PrecisionBenefit',y.Precision-x.Precision,'OriginalMSE',x.MSE,'CandidateMSE',y.MSE, ...
                        'MSEBenefit',x.MSE-y.MSE,'InputIdentical',true); %#ok<AGROW>
                end
            end
        end
    end
    C=table();if isempty(rows),return;end
    C=struct2table(vertcat(rows{:}));writetable(C,fullfile(ctx.output,'comparison_to_original_paired.csv'));
    S=groupsummary(C,{'Stage','Network','Condition','Method'},'mean', ...
        {'OriginalPrecision','CandidatePrecision','PrecisionBenefit','OriginalMSE','CandidateMSE','MSEBenefit'});
    writetable(S,fullfile(ctx.output,'comparison_to_original_summary.csv'));
end

function J=rr_jobs(ctx)
    quick=strcmp(ctx.profile,'quick');nr=30;if quick,nr=1;end
    stages={'main','ablation','measurement','snr','parameter','sourcecount','lsr'};
    nets={'IEEE33','IEEE69','IEEE123'};J=struct('stage',{},'net',{},'conditions',{},'reps',{},'folder',{});
    for si=1:numel(stages)
        st=stages{si};
        for ni=1:3
            net=nets{ni};
            if strcmp(st,'ablation')&&strcmp(net,'IEEE123'),continue;end
            if ismember(st,{'parameter','lsr'})&&strcmp(net,'IEEE69'),continue;end
            if strcmp(st,'sourcecount')&&~strcmp(net,'IEEE33'),continue;end
            J(end+1)=struct('stage',st,'net',net,'conditions',pub_design(st,net,quick), ...
                'reps',nr,'folder',fullfile(ctx.output,fx_stage_folder(st),net)); %#ok<AGROW>
        end
    end
end

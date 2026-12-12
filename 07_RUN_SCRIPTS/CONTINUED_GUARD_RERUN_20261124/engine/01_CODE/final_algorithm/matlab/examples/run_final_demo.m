function T = run_final_demo(profile)
%RUN_FINAL_DEMO Four finite cases across three network models.
% This is a functional smoke test, NOT a formal performance result.
% Usage: startup_final; T=run_final_demo('quick');
% quick: 16 wolves, 40 iterations. formal: frozen 90/600 or 110/750.
    if nargin<1||isempty(profile), profile='quick';end
    profile=lower(char(profile));
    assert(any(strcmp(profile,{'quick','formal'})));
    here=fileparts(mfilename('fullpath'));
    root=fileparts(here);
    addpath(genpath(root));
    cases={'IEEE33_M14','IEEE33_M20','IEEE69_M35','IEEE123derived_M55'};
    row=struct('Case',{},'RuntimeSec',{},'Objective',{},'SelectedSupport',{},...
        'ExactForDemo',{},'PrecisionForDemo',{},'RealFits',{},'VirtualFits',{});
    for i=1:numel(cases)
        name=cases{i};
        inp=load(fullfile(here,'data',[name '_input.mat']));
        opts=struct('Seed',13000+i,'SNR_dB',inp.SNR_dB);
        if strcmp(profile,'quick'),opts.PopulationSize=16;opts.MaxIter=40;end
        res=mcp_dagwo_final(inp.Z,inp.U,inp.lineData,inp.K,opts);
        % The truth file is used only AFTER the solver completes, for demo scoring.
        truth=load(fullfile(here,'data',[name '_truth_ONLY_FOR_EVALUATION.mat']));
        s=sort(double(truth.trueSupport(:)'));
        overlap=numel(intersect(res.selectedSupport,s));
        r=struct('Case',string(name),'RuntimeSec',res.totalSeconds,...
            'Objective',res.optimizerObjective,...
            'SelectedSupport',string(mat2str(res.selectedSupport)),...
            'ExactForDemo',isequal(res.selectedSupport,s),...
            'PrecisionForDemo',overlap/numel(s),...
            'RealFits',res.refinementDiagnostics.fitCount,...
            'VirtualFits',res.refinementDiagnostics.virtualFitCount);
        row(end+1)=r; %#ok<AGROW>
        assert(all(isfinite(res.estimatedCurrent)));
        fprintf('DEMO %s => support %s, %d/%d constrained fits, %.3f s\n',...
            name,mat2str(res.selectedSupport),r.RealFits,r.VirtualFits,r.RuntimeSec);
    end
    T=struct2table(row);
    disp(T);
end

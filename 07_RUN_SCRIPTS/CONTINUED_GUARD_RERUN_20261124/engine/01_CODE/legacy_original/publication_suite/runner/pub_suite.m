function pub_suite(stage, network, quick)
% PUB_SUITE('check'|'smoke'|'main'|'measurement'|'snr'|'ablation'|
%           'parameter'|'lsr'|'sourcecount'|'export', 'IEEE33'|'IEEE69'|'IEEE123')
% Original algorithms, objective, baselines and 33/69 feeder data are intact.
if nargin<1||isempty(stage),stage='check';end
if nargin<2||isempty(network),network='ALL';end
if nargin<3,quick=false;end
startup_publication();
stage=lower(char(string(stage))); network=upper(char(string(network)));
valid={'IEEE33','IEEE69','IEEE123'};
if strcmp(stage,'check')
    pub_check();return;
elseif strcmp(stage,'setup123')
    pub_prepare_ieee123(true);return;
elseif strcmp(stage,'export')
    pub_export_all();return;
end
if strcmp(stage,'smoke')
    stages={'main','measurement','snr','ablation','parameter','lsr','sourcecount'};
    quick=true;
else
    stages={stage};
end
assert(all(ismember(stages,{'main','measurement','snr','ablation','parameter','lsr','sourcecount'})), ...
    'Unknown stage. See RUN_ORDER.md');
if strcmp(network,'ALL'),nets=valid;else
    assert(ismember(network,valid),'Unknown network %s',network);
    nets={network};
end
for s=1:numel(stages)
    for n=1:numel(nets)
        if ismember(stages{s},{'ablation','parameter','lsr'}) && strcmp(nets{n},'IEEE69'),continue;end
        if strcmp(stages{s},'sourcecount') && ~strcmp(nets{n},'IEEE33'),continue;end
        pub_run_stage(stages{s},nets{n},quick);
    end
end
end

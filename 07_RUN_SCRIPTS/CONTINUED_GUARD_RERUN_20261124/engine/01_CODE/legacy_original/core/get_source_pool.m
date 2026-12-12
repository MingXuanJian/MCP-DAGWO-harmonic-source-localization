function sourcePool = get_source_pool(networkName)
%GET_SOURCE_POOL Deterministic source-node pool for source-count experiments.

    if nargin < 1 || isempty(networkName)
        networkName = 'IEEE33';
    end
    networkName = upper(string(networkName));

    switch networkName
        case "IEEE33"
            sourcePool = [16,18,25,31,32,7,11,14,22,29];
        case "IEEE69"
            sourcePool = [18,27,45,58,65,10,24,35,52,69];
        otherwise
            error('Unsupported networkName: %s.', networkName);
    end
end

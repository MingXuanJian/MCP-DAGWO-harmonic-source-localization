function cfg = prepare_case_config(cfg)
%PREPARE_CASE_CONFIG Validate and complete cfg fields before running a case.

    if ~isfield(cfg,'network') || isempty(cfg.network)
        if isfield(cfg,'networkName') && ~isempty(cfg.networkName)
            cfg.network = cfg.networkName;
        else
            cfg.network = 'IEEE33';
        end
    end
    cfg.network = char(upper(string(cfg.network)));
    cfg.networkName = cfg.network;

    switch upper(cfg.network)
        case 'IEEE33'
            expectedN = 33;
        case 'IEEE69'
            expectedN = 69;
        otherwise
            error('Unsupported cfg.network: %s.', cfg.network);
    end

    if ~isfield(cfg,'node_num') || isempty(cfg.node_num) || cfg.node_num ~= expectedN
        cfg.node_num = expectedN;
    end
    if ~isfield(cfg,'fixed_nodes') || isempty(cfg.fixed_nodes)
        cfg.fixed_nodes = 1;
    end
    if ~isfield(cfg,'source_current') || isempty(cfg.source_current)
        cfg.source_current = 1 + 0j;
    end
    if ~isfield(cfg,'source_nodes') || isempty(cfg.source_nodes)
        cfg = set_network_preset(cfg,cfg.network);
    end
    if ~isfield(cfg,'K_known') || isempty(cfg.K_known)
        cfg.K_known = numel(cfg.source_nodes);
    end
    if ~isfield(cfg,'meas_nodes') || isempty(cfg.meas_nodes)
        if strcmpi(cfg.network,'IEEE33')
            cfg.meas_nodes = get_measurement_set(20,'IEEE33');
        else
            cfg.meas_nodes = get_measurement_set(30,'IEEE69');
        end
    end

    % Basic validation.
    badSources = setdiff(cfg.source_nodes,1:cfg.node_num);
    badMeas = setdiff(cfg.meas_nodes,1:cfg.node_num);
    if ~isempty(badSources)
        error('source_nodes contain invalid node(s): %s', mat2str(badSources));
    end
    if ~isempty(badMeas)
        error('meas_nodes contain invalid node(s): %s', mat2str(badMeas));
    end
end

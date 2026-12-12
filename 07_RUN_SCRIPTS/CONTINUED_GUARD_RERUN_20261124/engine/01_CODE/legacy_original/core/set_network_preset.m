function cfg = set_network_preset(cfg,networkName)
%SET_NETWORK_PRESET Configure benchmark feeder, source nodes, and measurements.
%
% Usage:
%   cfg = set_network_preset(cfg,'IEEE33');
%   cfg = set_network_preset(cfg,'IEEE69');

    networkName = upper(string(networkName));
    cfg.network = char(networkName);
    cfg.networkName = cfg.network;
    cfg.fixed_nodes = 1;
    cfg.h = 5;
    cfg.source_current = 1 + 0j;

    switch networkName
        case "IEEE33"
            cfg.node_num = 33;
            cfg.source_nodes = [16,18,25,31,32];
            cfg.meas_nodes = get_measurement_set(20,'IEEE33');
        case "IEEE69"
            cfg.node_num = 69;
            % Five dispersed harmonic sources across the trunk and laterals.
            % These are synthetic benchmark sources for scalability validation.
            cfg.source_nodes = [18,27,45,58,65];
            cfg.meas_nodes = get_measurement_set(30,'IEEE69');
        otherwise
            error('Unsupported networkName: %s. Use IEEE33 or IEEE69.', networkName);
    end

    cfg.K_known = numel(cfg.source_nodes);
end

function [line_data,node_num] = get_network_data(networkName)
%GET_NETWORK_DATA Return distribution feeder line data.

    if nargin < 1 || isempty(networkName)
        networkName = 'IEEE33';
    end
    networkName = upper(string(networkName));

    switch char(networkName)
        case 'IEEE33'
            line_data = get_ieee33_data();
            node_num = 33;
        case 'IEEE69'
            line_data = get_ieee69_data();
            node_num = 69;
        otherwise
            error('Unsupported networkName: %s.', networkName);
    end
end

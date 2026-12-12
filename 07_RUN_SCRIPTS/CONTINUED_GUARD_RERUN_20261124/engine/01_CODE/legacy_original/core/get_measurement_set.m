function meas_nodes = get_measurement_set(M,networkName)
%GET_MEASUREMENT_SET Predefined measurement-node configurations.
%
% IEEE33:
%   M=20: Spark-based 20-point setup used in the LASSO paper.
%   M=12: optimized 12-point setup reported in the LASSO paper.
%
% IEEE69:
%   Synthetic distributed PMU configurations for scalability validation.
%   The sets spread measurements along the trunk and laterals and include
%   representative end nodes to strengthen observability.

    if nargin < 2 || isempty(networkName)
        networkName = 'IEEE33';
    end
    networkName = upper(string(networkName));

    switch networkName
        case "IEEE33"
            switch M
                case 20
                    meas_nodes = [2,3,5,6,7,9,11,13,15,16,17,18,19,21,23,25,27,29,31,33];
                case 18
                    meas_nodes = [2,3,5,6,7,9,11,13,15,16,17,18,19,21,25,29,31,33];
                case 16
                    meas_nodes = [2,3,5,7,9,11,13,15,16,18,19,21,25,29,31,33];
                case 14
                    meas_nodes = [2,5,7,9,11,13,15,17,18,21,25,29,31,33];
                case 12
                    meas_nodes = [2,5,7,9,11,13,17,21,25,29,31,33];
                otherwise
                    base = [2,3,5,6,7,9,11,13,15,16,17,18,19,21,23,25,27,29,31,33];
                    if M > numel(base)
                        error('Unsupported IEEE33 M=%d. Maximum predefined M is 20.', M);
                    end
                    meas_nodes = sort(base(round(linspace(1,numel(base),M))));
            end

        case "IEEE69"
            switch M
                case 35
                    meas_nodes = [2,4,6,8,10,12,14,16,18,20,22,24,27,29,31,33,35,37,39,41,43,45,47,49,51,53,55,57,59,61,63,65,67,68,69];
                case 30
                    meas_nodes = [2,4,6,9,12,15,18,21,24,27,30,33,35,37,39,42,45,48,51,52,53,55,57,59,61,63,65,67,68,69];
                case 25
                    meas_nodes = [2,5,8,11,14,18,21,24,27,30,33,35,38,41,45,48,51,54,57,60,63,65,67,68,69];
                case 20
                    meas_nodes = [2,5,8,12,16,18,22,27,31,35,39,43,45,49,53,57,61,65,68,69];
                case 16
                    meas_nodes = [2,6,10,14,18,24,27,33,39,45,51,57,61,65,68,69];
                case 12
                    meas_nodes = [2,8,14,18,27,35,45,53,61,65,68,69];
                otherwise
                    base = [2,4,6,8,10,12,14,16,18,20,22,24,27,29,31,33,35,37,39,41,43,45,47,49,51,53,55,57,59,61,63,65,67,68,69];
                    if M > numel(base)
                        error('Unsupported IEEE69 M=%d. Maximum predefined M is 35.', M);
                    end
                    meas_nodes = sort(base(round(linspace(1,numel(base),M))));
            end

        otherwise
            error('Unsupported networkName: %s.', networkName);
    end

    meas_nodes = sort(unique(meas_nodes(:)'));
    if numel(meas_nodes) ~= M
        warning('Requested M=%d, returned %d unique measuring nodes for %s.', M, numel(meas_nodes), networkName);
    end
end

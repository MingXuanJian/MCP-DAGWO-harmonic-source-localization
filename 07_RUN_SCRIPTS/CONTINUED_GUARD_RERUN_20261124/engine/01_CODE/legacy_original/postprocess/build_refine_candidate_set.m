function candidateSet = build_refine_candidate_set(q,model,cfg,opt,line_data,supportInitial)
%BUILD_REFINE_CANDIDATE_SET Build candidate set for topology-aware LSR.
%
% Candidate sources:
%   1) Initial Top-K support from MCP-DAGWO;
%   2) High-amplitude nodes in the MCP-DAGWO solution;
%   3) One-hop and optional two-hop topology neighbors of (1) and (2);
%   4) Measuring nodes and optional measuring-node neighbors;
%   5) Extra nodes ranked by amplitude and residual correlation.
%
% Important: initial support, high-amplitude nodes and their graph neighbors
% are mandatory and are not removed by the candidate cap.

    I_pre = q_to_full_current(q,model);
    mag = abs(I_pre);
    mag(cfg.fixed_nodes) = -inf;

    finiteMag = mag(isfinite(mag));
    maxMag = max(finiteMag);
    if isempty(maxMag) || ~isfinite(maxMag) || maxMag <= 0
        maxMag = 1;
    end

    [~,ord] = sort(mag,'descend');
    topL = ord(1:min(opt.refineTopCandidateCount,numel(ord)));

    mandatory = unique([supportInitial(:); topL(:)]');

    % Add topology neighbors. For larger systems, two-hop neighbors are useful
    % for correcting adjacent-node and near-adjacent-node ambiguity.
    hopDepth = get_option(opt,'refineNeighborDepth',1);
    neigh = mandatory;
    frontier = mandatory;
    for h = 1:hopDepth
        newFrontier = [];
        for n = frontier(:)'
            newFrontier = [newFrontier, graph_neighbors(n,line_data)]; %#ok<AGROW>
        end
        newFrontier = unique(newFrontier);
        neigh = unique([neigh(:); newFrontier(:)]');
        frontier = newFrontier;
    end
    mandatory = unique([mandatory(:); neigh(:)]');

    % Measuring nodes and their neighbors are strong physical candidates.
    measPool = setdiff(cfg.meas_nodes,cfg.fixed_nodes);
    if get_option(opt,'refineIncludeMeasurementNeighbors',true)
        measNeigh = [];
        for n = measPool(:)'
            measNeigh = [measNeigh, graph_neighbors(n,line_data)]; %#ok<AGROW>
        end
        measPool = unique([measPool(:); measNeigh(:)]');
    end

    mandatory = setdiff(mandatory,cfg.fixed_nodes);
    mandatory = mandatory(ismember(mandatory,model.var_nodes));
    measPool = measPool(ismember(measPool,model.var_nodes));

    if isempty(mandatory)
        mandatory = sort(unique(supportInitial(:)'));
    end

    optional = setdiff(measPool, mandatory);
    qcol = q(:);
    residual = model.y - model.A*qcol;
    score = zeros(size(optional));
    for ii = 1:numel(optional)
        n = optional(ii);
        vidx = find(model.var_nodes == n,1);
        ampScore = mag(n)/(maxMag + eps);
        if isempty(vidx) || norm(residual) < eps
            corrScore = 0;
        else
            corrScore = abs(model.A(:,vidx)'*residual)/(norm(model.A(:,vidx))*norm(residual)+eps);
        end
        score(ii) = ampScore + 0.30*corrScore;
    end
    [~,ordOpt] = sort(score,'descend');

    maxC = opt.refineMaxCandidates;
    if numel(mandatory) >= maxC
        candidateSet = mandatory;
    else
        slots = maxC - numel(mandatory);
        fill = optional(ordOpt(1:min(slots,numel(ordOpt))));
        candidateSet = unique([mandatory(:); fill(:)]');
    end

    if numel(candidateSet) < cfg.K_known
        candidateSet = sort(unique([candidateSet(:); supportInitial(:)]'));
    end

    candidateSet = sort(unique(candidateSet(:)'));
end

function v = get_option(opt,field,defaultValue)
    if isstruct(opt) && isfield(opt,field) && ~isempty(opt.(field))
        v = opt.(field);
    else
        v = defaultValue;
    end
end

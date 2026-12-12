function [bestSupport,info] = support_refinement_exhaustive(candidateSet,initialSupport,Z_meas,U_meas,cfg,opt)
%SUPPORT_REFINEMENT_EXHAUSTIVE Topology-aware support-set refinement.
%
% The routine first tries exact enumeration if the candidate set is small.
% If the candidate set is too large, it performs beam-search plus local-swap
% refinement. This is designed for IEEE69 and high-K scenarios where full
% enumeration may be too expensive.

    candidateSet = sort(unique(candidateSet(:)'));
    K = cfg.K_known;

    if numel(candidateSet) < K
        candidateSet = sort(unique([candidateSet(:); initialSupport(:)]'));
    end

    bestSupport = sort(initialSupport(:)');
    [bestScore,~] = support_score_ridge(bestSupport,Z_meas,U_meas,cfg,opt);

    nCand = numel(candidateSet);
    maxComb = get_option(opt,'refineMaxCombinations',250000);
    nComb = safe_nchoosek_count(nCand,K,maxComb);

    if nComb <= maxComb
        combs = nchoosek(candidateSet,K);
        for i = 1:size(combs,1)
            s = sort(combs(i,:));
            [score,~] = support_score_ridge(s,Z_meas,U_meas,cfg,opt);
            if score < bestScore
                bestScore = score;
                bestSupport = s;
            end
        end
        info.method = 'exhaustive';
        info.numCombinations = size(combs,1);
        info.totalCombinationsSkipped = 0;
    else
        [beamSupport,beamScore,nBeam] = support_refinement_beam(candidateSet,bestSupport,bestScore,Z_meas,U_meas,cfg,opt);
        if beamScore < bestScore
            bestSupport = beamSupport;
            bestScore = beamScore;
        end
        [bestSupport,bestScore,nSwap] = support_refinement_local_swap(candidateSet,bestSupport,bestScore,Z_meas,U_meas,cfg,opt);
        info.method = 'beam+local-swap';
        info.numCombinations = nBeam + nSwap;
        info.totalCombinationsSkipped = nComb;
    end

    info.bestScore = bestScore;
end

function count = safe_nchoosek_count(n,k,cap)
    if k < 0 || k > n
        count = 0; return;
    end
    k = min(k,n-k);
    count = 1;
    for i = 1:k
        count = count * (n-k+i) / i;
        if count > cap
            count = cap + 1;
            return;
        end
    end
    count = round(count);
end

function [bestSupport,bestScore,nTest] = support_refinement_beam(candidateSet,initialSupport,initialScore,Z_meas,U_meas,cfg,opt)
    K = cfg.K_known;
    nTest = 0;
    bestSupport = sort(initialSupport(:)');
    bestScore = initialScore;

    beamWidth = get_option(opt,'refineBeamWidth',250);
    candLimit = get_option(opt,'refineBeamCandidateLimit',45);

    % Rank candidates by single-node residual score and by whether they are in
    % the initial support. This uses only measurements, not true labels.
    singleScore = inf(numel(candidateSet),1);
    for i = 1:numel(candidateSet)
        s = candidateSet(i);
        [singleScore(i),~] = support_score_ridge(s,Z_meas,U_meas,cfg,opt);
        if ismember(s,initialSupport)
            singleScore(i) = singleScore(i) * 0.90;
        end
    end
    [~,ord] = sort(singleScore,'ascend');
    candidateSet = candidateSet(ord(1:min(candLimit,numel(ord))));
    candidateSet = sort(unique([candidateSet(:); initialSupport(:)]'));

    beam.supports = {[]};
    beam.scores = 0;

    for depth = 1:K
        newSupports = {};
        newScores = [];
        for b = 1:numel(beam.supports)
            base = beam.supports{b};
            remaining = setdiff(candidateSet,base);
            for c = 1:numel(remaining)
                s = sort([base, remaining(c)]);
                if numel(s) ~= depth
                    continue;
                end
                [score,~] = support_score_ridge(s,Z_meas,U_meas,cfg,opt);
                nTest = nTest + 1;
                newSupports{end+1,1} = s; %#ok<AGROW>
                newScores(end+1,1) = score; %#ok<AGROW>
            end
        end
        if isempty(newScores)
            break;
        end
        [newScores,ord] = sort(newScores,'ascend');
        keep = ord(1:min(beamWidth,numel(ord)));
        beam.supports = newSupports(keep);
        beam.scores = newScores(1:numel(keep));
    end

    for b = 1:numel(beam.supports)
        s = sort(beam.supports{b});
        if numel(s) == K
            [score,~] = support_score_ridge(s,Z_meas,U_meas,cfg,opt);
            nTest = nTest + 1;
            if score < bestScore
                bestScore = score;
                bestSupport = s;
            end
        end
    end
end

function [bestSupport,bestScore,nTest] = support_refinement_local_swap(candidateSet,bestSupport,bestScore,Z_meas,U_meas,cfg,opt)
    nTest = 0;
    K = cfg.K_known;
    bestSupport = sort(bestSupport(:)');
    candidateSet = sort(unique(candidateSet(:)'));

    maxPass = get_option(opt,'refineLocalSwapPasses',6);
    improved = true;
    pass = 0;
    while improved && pass < maxPass
        improved = false;
        pass = pass + 1;
        current = bestSupport;
        outside = setdiff(candidateSet,current);

        for ii = 1:numel(current)
            for jj = 1:numel(outside)
                s = current;
                s(ii) = outside(jj);
                s = sort(unique(s));
                if numel(s) ~= K
                    continue;
                end
                [score,~] = support_score_ridge(s,Z_meas,U_meas,cfg,opt);
                nTest = nTest + 1;
                if score < bestScore
                    bestScore = score;
                    bestSupport = s;
                    improved = true;
                    current = bestSupport;
                    outside = setdiff(candidateSet,current);
                end
            end
        end
    end
end

function v = get_option(opt,field,defaultValue)
    if isstruct(opt) && isfield(opt,field) && ~isempty(opt.(field))
        v = opt.(field);
    else
        v = defaultValue;
    end
end

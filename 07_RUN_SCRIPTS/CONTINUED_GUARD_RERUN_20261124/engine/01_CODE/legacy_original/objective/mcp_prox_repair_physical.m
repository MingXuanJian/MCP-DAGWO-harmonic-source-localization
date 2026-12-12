function q = mcp_prox_repair_physical(q,model,opt,it,MaxIt)
    q = q(:)';
    Iphy = q(:) ./ model.scaleVec(:);
    prog = it/max(1,MaxIt);
    lam = opt.proxLambda0 + (opt.proxLambdaFinal-opt.proxLambda0)*sqrt(prog);
    gamma = opt.gammaMCP;
    x = max(Iphy,0);
    xNew = zeros(size(x));
    idx1 = x <= lam;
    idx2 = x > lam & x <= gamma*lam;
    idx3 = x > gamma*lam;
    xNew(idx1) = 0;
    xNew(idx2) = gamma*(x(idx2)-lam)/(gamma-1);
    xNew(idx3) = x(idx3);
    if opt.maxSupport > 0
        active = find(xNew > 0);
        if numel(active) > opt.maxSupport
            [~,ord] = sort(xNew(active),'descend');
            keep = active(ord(1:opt.maxSupport)); drop = setdiff(active,keep);
            xNew(drop) = 0;
        end
    end
    q = (xNew(:).*model.scaleVec(:))';
end

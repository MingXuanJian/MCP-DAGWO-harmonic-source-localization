function rho = mcp_penalty(theta,lambda,gamma)
    theta = abs(theta); rho = zeros(size(theta));
    idx = theta <= gamma*lambda;
    rho(idx) = lambda.*theta(idx) - theta(idx).^2./(2*gamma);
    rho(~idx) = 0.5*gamma*lambda^2;
end

%% ========================================================================
% Postprocessing
% ========================================================================

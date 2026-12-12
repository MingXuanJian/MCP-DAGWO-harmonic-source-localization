function met = evaluate_localization(I_est,I_true,support,trueSupport,Z_meas,U_meas)
    support = unique(support(:)'); trueSupport = unique(trueSupport(:)');
    TP = numel(intersect(support,trueSupport)); FP = numel(setdiff(support,trueSupport)); FN = numel(setdiff(trueSupport,support));
    met.TP = TP; met.FP = FP; met.FN = FN;
    met.precision = TP/max(1,TP+FP); met.recall = TP/max(1,TP+FN);
    met.mse = mean(abs(I_est-I_true).^2);
    met.relRes = norm(U_meas-Z_meas*I_est)/(norm(U_meas)+eps);
end

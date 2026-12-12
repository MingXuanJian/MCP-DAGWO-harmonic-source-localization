function x = solve_min_norm_ls(A,y)
    x = A' * ((A*A' + 1e-10*eye(size(A,1))) \ y); x = max(x,0);
end

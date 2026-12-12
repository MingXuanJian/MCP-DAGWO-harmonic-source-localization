function x = solve_ridge(A,y,alpha)
    x = (A'*A + alpha*eye(size(A,2))) \ (A'*y); x = max(x,0);
end

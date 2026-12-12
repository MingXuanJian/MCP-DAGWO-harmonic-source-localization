function x = solve_fista_nonnegative_lasso(A,y,lambda,maxIter)
    p = size(A,2); x = zeros(p,1); z = x; t = 1; L = norm(A)^2 + eps;
    for k = 1:maxIter
        grad = A'*(A*z-y); v = z - grad/L; xNew = max(v-lambda/L,0);
        tNew = (1+sqrt(1+4*t^2))/2; z = xNew + ((t-1)/tNew)*(xNew-x); x = xNew; t = tNew;
    end
end

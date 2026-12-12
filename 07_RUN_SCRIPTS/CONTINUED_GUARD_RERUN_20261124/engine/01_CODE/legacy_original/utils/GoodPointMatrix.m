function X = GoodPointMatrix(n,d)
    ps = FirstNPrimes(d); idx = (1:n)'; X = zeros(n,d);
    for j = 1:d, X(:,j) = mod(idx*sqrt(ps(j)),1); end
end

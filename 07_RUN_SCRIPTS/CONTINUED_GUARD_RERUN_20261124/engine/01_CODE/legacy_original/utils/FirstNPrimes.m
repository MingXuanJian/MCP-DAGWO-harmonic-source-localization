function ps = FirstNPrimes(k)
    limit = max(100,20*k); ps = primes(limit);
    while numel(ps) < k, limit = limit*2; ps = primes(limit); end
    ps = ps(1:k);
end

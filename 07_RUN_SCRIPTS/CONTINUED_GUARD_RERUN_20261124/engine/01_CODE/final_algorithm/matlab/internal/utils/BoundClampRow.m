function x = BoundClampRow(x,lb,ub)
    x = max(x,lb); x = min(x,ub);
end

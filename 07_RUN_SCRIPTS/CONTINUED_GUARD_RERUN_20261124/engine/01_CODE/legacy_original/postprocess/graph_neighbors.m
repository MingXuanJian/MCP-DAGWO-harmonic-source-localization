function neigh = graph_neighbors(node,line_data)
    a = line_data(:,1); b = line_data(:,2);
    neigh = [b(a==node); a(b==node)]';
end

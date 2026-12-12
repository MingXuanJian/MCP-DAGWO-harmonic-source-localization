function Z_bus_h = form_zbus_harmonic(line_data,node_num,h)
    Y = zeros(node_num,node_num);
    for k = 1:size(line_data,1)
        n1 = line_data(k,1); n2 = line_data(k,2); r = line_data(k,3); x = line_data(k,4);
        z_line = r + 1j*h*x; y_line = 1/z_line;
        Y(n1,n1) = Y(n1,n1)+y_line; Y(n2,n2) = Y(n2,n2)+y_line;
        Y(n1,n2) = Y(n1,n2)-y_line; Y(n2,n1) = Y(n2,n1)-y_line;
    end
    Y(1,1) = Y(1,1) + 1e6; Z_bus_h = inv(Y);
end

%% ========================================================================
% Utilities
% ========================================================================

function h=rr_input_hash(cd)
    md=java.security.MessageDigest.getInstance('SHA-256');
    for name={'Z_meas','U_meas','line_data'}
        x=double(cd.(name{1}));
        md.update(typecast(uint64(size(x)),'uint8'));
        md.update(typecast(real(x(:)),'uint8'));md.update(typecast(imag(x(:)),'uint8'));
    end
    h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2)',1,[]));
end

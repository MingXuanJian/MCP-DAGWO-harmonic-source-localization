function seed=fx_input_seed(net,M,SNR,K,rep)
%FX_INPUT_SEED PAIRED input, independent of stage, lambda, gamma and policy.
% MATLAB R2025a Java SHA-256; stable 31-bit seed on the same input identity.
key=sprintf('%s|M%d|SNR%g|K%d|rep%d',upper(char(net)),M,SNR,K,rep);
md=java.security.MessageDigest.getInstance('SHA-256');
md.update(uint8(key));
dig=typecast(md.digest(),'uint8');
seed=double(mod(typecast(dig(1:4),'uint32'),uint32(2147483646)))+1;
end

function seed=pub_seed(stage,net,c,rep)
% Deterministic seeds independent of execution order and resume.
key=sprintf('%s|%s|%s|%d',stage,net,c.Key,rep);
b=double(uint8(key));
h=mod(sum(b.*(1:numel(b))),700000);
seed=530000+floor(h);
end

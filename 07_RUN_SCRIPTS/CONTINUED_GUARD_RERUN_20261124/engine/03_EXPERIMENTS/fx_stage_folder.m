function folder=fx_stage_folder(stage)
switch lower(char(stage))
 case 'main',folder='01_main';
 case 'measurement',folder='02_measurement';
 case 'snr',folder='03_snr';
 case 'ablation',folder='04_ablation';
 case 'parameter',folder='05_parameter';
 case 'lsr',folder='06_lsr';
 case 'sourcecount',folder='07_sourcecount';
 otherwise,error('Unknown stage: %s',stage);
end
end

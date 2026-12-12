function c=make_ieee33_ieee69_case(feeder,measurementCount,noiseDB,seed)
%MAKE_IEEE33_IEEE69_CASE Optional fresh synthetic forward data, not user truths.
% This convenience generator does not supply IEEE123-derived topology.
% Truth must never be supplied to the algorithm, only evaluation scripts.
    if nargin<4,seed=10;end
    if nargin<3,noiseDB=40;end
    if nargin<2,measurementCount=20;end
    feeder=upper(char(feeder));
    switch feeder
        case 'IEEE33',lineData=get_ieee33_data();N=33;S=[16,18,25,31,32];
        case 'IEEE69',lineData=get_ieee69_data();N=69;S=[18,27,45,58,65];
        otherwise,error('Supported: IEEE33/IEEE69. For the derived 125-bus model use example .mat.');
    end
    M=get_measurement_set(measurementCount,feeder);
    Zbus=form_zbus_harmonic(lineData,N,5);
    Z=build_selection_matrix(M,N)*Zbus;
    truth=zeros(N,1);truth(S)=1;
    prior=rng;rngGuard=onCleanup(@()rng(prior)); %#ok<NASGU>
    rng(seed,'twister');
    U=add_complex_awgn(Z*truth,noiseDB);
    c=struct('Z',Z,'U',U,'lineData',lineData,'K',numel(S),...
        'SNR_dB',noiseDB,'truthSupport',S,'truthCurrent',truth);
end

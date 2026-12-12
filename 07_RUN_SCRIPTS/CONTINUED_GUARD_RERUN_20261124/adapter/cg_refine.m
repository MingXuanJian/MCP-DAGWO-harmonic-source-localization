function [S,I,dg]=cg_refine(q,allQ,model,cfg,opt,lineData,Z,U)
% Retain GuardBeam, continue only its strong-residual-gain early-return branch.
% No labels/true currents/network identity are accepted by this function.
    total=tic;
    [S0,I0,base]=sa_guarded_refine(q,allQ,model,cfg,opt,lineData,Z,U);
    S=S0;I=I0;beam=struct();pred=struct();extraFits=0;gain=NaN;se=NaN;accepted=false;
    continued=base.rawScore-base.fullScore>base.guard;
    if continued
        assert(isequal(S0,base.frozenSupport));
        qinc=I0(model.var_nodes(:)).*model.scaleVec(:);
        settings=struct('FitBudget',260,'BeamWidth',3,'Rounds',6, ...
            'ProposalsPerRemoval',4,'SeedCap',4,'CVShortlist',6,'ComputeCV',false);
        beam=sa_refine(q,[qinc(:)';allQ],model,cfg,opt,lineData,Z,U,settings);
        pred=sa_predictive_guard(Z,U,base.rawSupport,S0,beam.supports(beam.cvShortlist,:),opt,cfg.SNR_dB);
        incumbent=pred.originalFullIndex;
        eligible=find(pred.scores<=pred.scores(incumbent)+32*eps(max(1,pred.scores(incumbent))));
        [~,jj]=min(pred.cvScores(eligible));j=eligible(jj);
        delta=pred.foldLoss(:,incumbent)-pred.foldLoss(:,j);
        gain=sum(delta);se=sqrt(size(pred.foldLoss,1))*std(delta);
        if gain>se+1e-12
            S=pred.supports(j,:);I=pred.currents(:,j);accepted=true;
        end
        extraFits=beam.fitCount+pred.fitCount;
    end
    dg=struct('base',base,'continued',continued,'accepted',accepted,'beam',beam, ...
        'predictive',pred,'gainOverIncumbent',gain,'pairedSE',se,'extraFits',extraFits, ...
        'totalFitsIncludingRaw',base.totalBoundedFitsIncludingRaw+extraFits, ...
        'seconds',toc(total),'guardSupport',S0,'guardCurrent',I0, ...
        'truthUsed',false,'independentTest',false);
end

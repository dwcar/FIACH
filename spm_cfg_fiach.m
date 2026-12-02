function toolbox = spm_cfg_fiach
%SPM_CFG_FIACH Configure FIACH as an SPM Batch job (SPM12/SPM25).

    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root, 'src'));
    addpath(fullfile(root, 'tools'));

    func = cfg_files;
    func.tag = 'func'; func.name = 'Functional image(s)';
    func.filter = 'image'; func.ufilter = '.*'; func.num = [1 Inf];
    func.help = {'Select one 4-D NIfTI, all indexed volumes from one 4-D run, or a sequence of 3-D images for this session. If using SPM Realign, connect its resliced-image output so all frames share one voxel grid.'};

    rp = cfg_files;
    rp.tag = 'rp'; rp.name = 'Realignment parameters (optional)';
    rp.filter = 'mat'; rp.ufilter = '.*'; rp.num = [0 1];
    rp.help = {'Optional six-column SPM realignment parameter text file for this session. Connect the matching Realignment Param File (Sess n) dependency.'};

    session = cfg_branch;
    session.tag = 'session'; session.name = 'Session';
    session.val = {func, rp};
    session.help = {'Define one independent fMRI session/run. Add one branch per run; functional images and motion parameters are paired within each branch.'};

    sessions = cfg_repeat;
    sessions.tag = 'session'; sessions.name = 'Sessions';
    sessions.values = {session}; sessions.num = [1 Inf];
    sessions.help = {'Add each fMRI run as a separate session. You can connect session-specific image and realignment outputs from earlier SPM modules.'};

    b0 = cfg_entry;
    b0.tag = 'b0'; b0.name = 'Field strength (T)';
    b0.strtype = 'e'; b0.num = [1 1]; b0.val = {3};
    b0.help = {'Magnetic field strength in Tesla.'};

    te = cfg_entry;
    te.tag = 'te'; te.name = 'Echo time (ms)';
    te.strtype = 'e'; te.num = [1 1]; te.val = {30};
    te.help = {'Echo time in milliseconds.'};

    tr = cfg_entry;
    tr.tag = 'tr'; tr.name = 'Repetition time (s)';
    tr.strtype = 'e'; tr.num = [1 1]; tr.val = {2};
    tr.help = {'Repetition time in seconds.'};

    profile = cfg_menu;
    profile.tag = 'profile'; profile.name = 'BOLD threshold profile';
    profile.labels = {'Conservative (R default)', 'Typical', 'Alternative typical'};
    profile.values = {'Conservative', 'Typical', 'AlternativeTypical'};
    profile.val = {'Conservative'};
    profile.help = {'Profile used to calculate the deterministic threshold.'};

    maskFile = cfg_files;
    maskFile.tag = 'file'; maskFile.name = 'User mask image';
    maskFile.filter = 'image'; maskFile.ufilter = '.*'; maskFile.num = [1 1];
    maskFile.help = {'One 3-D mask aligned to the functional image grid.'};

    automaticMask = cfg_branch;
    automaticMask.tag = 'automatic';
    automaticMask.name = '0 - Generate mask internally';
    automaticMask.val = {};
    automaticMask.help = {'Use FIACH automatic mask generation. No mask file is requested.'};

    userMask = cfg_branch;
    userMask.tag = 'user';
    userMask.name = '1 - Specify a user mask';
    userMask.val = {maskFile};
    userMask.help = {'Use a supplied 3-D mask. A mask image is required in this option.'};

    mask = cfg_choice;
    mask.tag = 'mask';
    mask.name = 'Use user mask? (0 = automatic, 1 = user-specified)';
    mask.values = {automaticMask, userMask};
    mask.val = {automaticMask};
    mask.help = {'Choose 0 to use FIACH internal mask generation, or 1 to select a user mask image.'};

    maxgap = cfg_entry;
    maxgap.tag = 'maxgap'; maxgap.name = 'Maximum interpolation gap (volumes)';
    maxgap.strtype = 'e'; maxgap.num = [1 1]; maxgap.val = {1};

    freq = cfg_entry;
    freq.tag = 'freq'; freq.name = 'High-pass period (s)';
    freq.strtype = 'e'; freq.num = [1 1]; freq.val = {128};

    nmads = cfg_entry;
    nmads.tag = 'nmads'; nmads.name = 'Stochastic threshold (MADs)';
    nmads.strtype = 'e'; nmads.num = [1 1]; nmads.val = {1.96};

    gmm = cfg_menu;
    gmm.tag = 'gmm'; gmm.name = 'GMM implementation';
    gmm.labels = {'R-compatible', 'FIACH_modified_ICH'};
    gmm.values = {'R', 'ModifiedICH'}; gmm.val = {'R'};

    posterior = cfg_entry;
    posterior.tag = 'posterior'; posterior.name = 'ICH posterior threshold';
    posterior.strtype = 'e'; posterior.num = [1 1]; posterior.val = {.5};

    overwrite = cfg_menu;
    overwrite.tag = 'overwrite'; overwrite.name = 'Overwrite existing outputs';
    overwrite.labels = {'No', 'Yes'}; overwrite.values = {false, true};
    overwrite.val = {false};

    plots = cfg_menu;
    plots.tag = 'plots'; plots.name = 'Write GMM diagnostic plot';
    plots.labels = {'No', 'Yes'}; plots.values = {false, true};
    plots.val = {false};

    exbranch = cfg_exbranch;
    exbranch.tag = 'fiach'; exbranch.name = 'FIACH denoising';
    exbranch.val = {sessions, b0, te, tr, profile, mask, ...
        maxgap, freq, nmads, gmm, posterior, overwrite, plots};
    exbranch.prog = @spm_run_fiach;
    exbranch.vout = @spm_fiach_vout;
    exbranch.help = {'Run the FIACH retrospective fMRI noise-control pipeline.'};

    toolbox = cfg_choice;
    toolbox.tag = 'fiach'; toolbox.name = 'FIACH';
    toolbox.values = {exbranch};
    toolbox.help = {'FIACH MATLAB toolbox for SPM12 and SPM25.'};
end

function dep = spm_fiach_vout(job)
%SPM_FIACH_VOUT Expose corrected images independently for each session.
    if ~isfield(job, 'session') || isempty(job.session)
        dep = cfg_dep;
        return;
    end
    for k = 1:numel(job.session)
        item = cfg_dep;
        item.sname = sprintf('FIACH corrected images (Session %d)', k);
        item.src_output = substruct('.', 'sessions', '()', {k}, '.', 'functionalFiles');
        item.tgt_spec = cfg_findspec({{'filter', 'image', 'strtype', 'e'}});
        if k == 1
            dep = item;
        else
            dep(end + 1) = item; %#ok<AGROW>
        end
    end
end

function out = spm_run_fiach(job)
%SPM_RUN_FIACH Execute an SPM Batch FIACH job.

    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root, 'src'));
    addpath(fullfile(root, 'tools'));

    sessions = fiach_batch_sessions(job);
    if isempty(sessions)
        error('spm_run_fiach:NoSessions', 'Add at least one FIACH session.');
    end
    threshold = fiach_bold_contrast(job.b0, job.te, 'Profile', job.profile);

    [maskFile, useMask] = fiach_batch_mask(job);
    if useMask && isempty(maskFile)
        error('spm_run_fiach:MaskRequired', ...
            ['Mask source is set to user mask, but no mask image was selected. ' ...
             'Choose a mask file or select FIACH automatic masking.']);
    end

    out.sessions = repmat(struct('functionalFiles', {{}}, 'result', []), numel(sessions), 1);
    for k = 1:numel(sessions)
        functional = fiach_batch_functional(sessions(k).func);
        if isempty(functional)
            error('spm_run_fiach:NoImages', ...
                'Select functional images for FIACH session %d.', k);
        end
        rpFile = fiach_batch_optional_file(sessions(k), 'rp');
        result = fiach(functional, threshold, job.tr, ...
            'RP', rpFile, 'Mask', maskFile, 'UseUserMask', useMask, ...
            'MaxGap', job.maxgap, 'Freq', job.freq, 'NMads', job.nmads, ...
            'GMMMethod', job.gmm, 'GMMPosteriorThreshold', job.posterior, ...
            'Overwrite', logical(job.overwrite), 'MakePlots', logical(job.plots));
        out.sessions(k).functionalFiles = result.functionalFiles;
        out.sessions(k).result = result;
    end
    out.threshold = threshold;
end

function sessions = fiach_batch_sessions(job)
% Accept repeated session branches and retain compatibility with saved jobs.
    if isfield(job, 'session') && ~isempty(job.session)
        sessions = job.session;
        if ~isstruct(sessions)
            error('spm_run_fiach:InvalidSessions', 'FIACH sessions must be a struct array.');
        end
    elseif isfield(job, 'func')
        % Compatibility with the original one-session Batch schema.
        sessions = struct('func', {job.func}, 'rp', {fiach_batch_optional_file(job, 'rp')});
    else
        sessions = struct([]);
    end
end

function functional = fiach_batch_functional(value)
% SPM cfg_files can supply a cell array or a padded character matrix.
    if isempty(value)
        functional = {};
    elseif ischar(value) || isstring(value)
        functional = cellstr(value);
    elseif iscell(value) && all(cellfun(@(x) ischar(x) || (isstring(x) && isscalar(x)), value))
        functional = cellfun(@char, value(:), 'UniformOutput', false);
    else
        error('spm_run_fiach:InvalidImages', ...
            'Functional images for each session must be a list of file paths.');
    end
    functional = cellfun(@strtrim, functional(:), 'UniformOutput', false);
    functional = functional(~cellfun(@isempty, functional));
end

function [file, useMask] = fiach_batch_mask(job)
% The current SPM config uses mutually exclusive auto/user mask branches.
% Also accept jobs saved with the earlier mask-file + usemask menu layout.
    file = [];
    useMask = false;
    if ~isfield(job, 'mask')
        useMask = fiach_batch_flag(job, 'usemask', false);
        return;
    end
    maskChoice = job.mask;
    if isstruct(maskChoice)
        if isfield(maskChoice, 'user')
            useMask = true;
            file = fiach_batch_optional_file(maskChoice.user, 'file');
        elseif isfield(maskChoice, 'automatic')
            return;
        else
            error('spm_run_fiach:InvalidMaskChoice', ...
                'Choose either automatic FIACH masking or the user-mask option.');
        end
        return;
    end

    % Backward compatibility for existing Batch jobs using the old schema.
    file = fiach_batch_optional_file(job, 'mask');
    useMask = fiach_batch_flag(job, 'usemask', false);
end

function file = fiach_batch_optional_file(job, fieldName)
% Optional cfg_files items can arrive empty, absent, or as SPM's sentinel.
    file = [];
    if ~isfield(job, fieldName), return; end
    value = job.(fieldName);
    if isempty(value), return; end
    if iscell(value)
        if isempty(value), return; end
        value = value{1};
    end
    if isstring(value) && isscalar(value), value = char(value); end
    if ischar(value)
        value = strtrim(value);
        if isempty(value) || strcmpi(value, '<UNDEFINED>'), return; end
        file = value;
        return;
    end
    error('spm_run_fiach:InvalidOptionalFile', ...
        'Optional Batch input "%s" must be empty or a single file path.', fieldName);
end

function flag = fiach_batch_flag(job, fieldName, defaultValue)
% Treat an omitted optional menu field as its automatic/default choice.
    flag = defaultValue;
    if ~isfield(job, fieldName), return; end
    value = job.(fieldName);
    if isempty(value), return; end
    if iscell(value)
        if isempty(value), return; end
        value = value{1};
    end
    if ischar(value) || (isstring(value) && isscalar(value))
        value = char(value);
        if strcmpi(strtrim(value), '<UNDEFINED>'), return; end
        if any(strcmpi(strtrim(value), {'true', 'yes', '1'}))
            flag = true;
            return;
        elseif any(strcmpi(strtrim(value), {'false', 'no', '0'}))
            flag = false;
            return;
        end
    end
    if (islogical(value) || isnumeric(value)) && isscalar(value) && isfinite(double(value))
        flag = logical(value);
        return;
    end
    error('spm_run_fiach:InvalidMaskChoice', ...
        'Batch mask-source choice must be a scalar true/false value.');
end

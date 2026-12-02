function varargout = spm_FIACH(varargin)
%SPM_FIACH Launch FIACH from the SPM Tools > FIACH toolbox menu.
%
% Install this repository as <SPM>/toolbox/FIACH so SPM12/SPM25 can discover
% this filename. The toolbox adds its bundled src/tools directories and
% opens the existing FIACH GUI.

    toolboxRoot = fileparts(mfilename('fullpath'));
    addpath(fullfile(toolboxRoot, 'src'));
    addpath(fullfile(toolboxRoot, 'tools'));
    if exist('spm', 'file') ~= 2
        error('spm_FIACH:SPMNotFound', ...
            'SPM12 or SPM25 must be on the MATLAB path before launching FIACH.');
    end
    spm('defaults', 'fmri');
    if exist('fiach_gui', 'file') ~= 2
        error('spm_FIACH:PackageIncomplete', ...
            'FIACH GUI was not found under %s. Check the toolbox installation.', toolboxRoot);
    end
    if nargout > 0
        [varargout{1:nargout}] = fiach_gui(varargin{:});
    else
        fiach_gui(varargin{:});
    end
end

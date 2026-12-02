# Using FIACH as an SPM toolbox

This package provides both an SPM Tools-menu launcher and an SPM Batch module.
The integration uses SPM's toolbox discovery convention and the `cfg_*` Batch
API shared by SPM12 and SPM25.

## Install

1. Use MATLAB with SPM12 or SPM25 installed and on the MATLAB path.
2. Place the complete package directory in that SPM installation's `toolbox`
   directory, with the final directory named exactly `FIACH`. For example:

   ```text
   <SPM installation>/toolbox/FIACH/spm_FIACH.m
   <SPM installation>/toolbox/FIACH/spm_cfg_fiach.m
   <SPM installation>/toolbox/FIACH/spm_run_fiach.m
   <SPM installation>/toolbox/FIACH/src/fiach.m
   ```

   If installing from the repository, clone it directly to that final
   directory, for example:

   ```text
   git clone https://github.com/dwcar/FIACH.git <SPM installation>/toolbox/FIACH
   ```
   SPM installations may be read-only; in that case use a writable SPM copy or
   have an administrator install the toolbox.
3. Start SPM. The graphical launcher appears under **Tools > FIACH**. The
   Batch module appears as **SPM > Tools > FIACH > FIACH denoising** (wording
   can vary slightly between SPM versions).

The `spm_FIACH.m` filename is intentional: SPM discovers toolbox launchers
whose names end with the containing toolbox folder name. Keep the folder named
`FIACH` if you want automatic discovery. No changes to SPM core files are
required.

## Batch settings

The Batch module accepts repeated, independent sessions. For each session,
select one 4-D functional NIfTI or a sequence of 3-D images, and optionally
connect that session's realignment-parameter dependency. This allows each
session's images and motion file to remain paired when upstream SPM Realign
modules provide separate outputs per session. The corrected images are exposed
as one FIACH dependency per session for downstream Batch modules.

FIACH needs all time points in a run to share a voxel grid. When connecting an
SPM Realign module, use its resliced-image output (for example, **Resliced
Images (Sess n)** from Estimate & Reslice), not the estimate-only image output
whose voxel data may remain unresliced.

SPM may represent a selected 4-D NIfTI as one file or as indexed frame paths
such as `run.nii,1`, `run.nii,2`, and so on. FIACH recognizes the latter as one
source run and writes a single corrected 4-D NIfTI, not a series of colliding
single-volume outputs. B0, TE, TR, the BOLD threshold profile, mask source,
maximum interpolation gap, high-pass period, stochastic MAD threshold, GMM
implementation, ICH posterior threshold, overwrite setting, and diagnostic-
plot setting are shared across sessions.

The mask control is a binary choice: select **0 - Generate mask internally**
to use FIACH's own mask generation, or **1 - Specify a user mask** to reveal
the required aligned 3-D mask-file selector.

The ModifiedICH method has the same Statistics and Machine Learning Toolbox
requirement as when calling `fiach` directly. R-compatible GMM is the default.

## Use outside SPM's toolbox directory

For a standalone session, add this repository root and SPM to the MATLAB path,
then run:

```matlab
setup_fiach('SPMRoot', 'C:\path\to\spm')
fiach_gui
```

The SPM menu and Batch auto-discovery are designed for an installation at
`<SPM>/toolbox/FIACH`; simply adding the repository to the MATLAB path enables
the API and standalone GUI, but does not register an SPM Tools-menu entry.

## Compatibility note

The integration uses standard SPM toolbox and Batch interfaces present in
SPM12 and SPM25. The Batch workflow has been smoke-tested in MATLAB R2022b
with SPM25, including multiple sessions, session-specific motion files,
session-specific output dependencies, indexed and unindexed 4-D inputs,
automatic masking, and user masking. SPM12 compatibility is based on the
shared Batch API and still needs a separate runtime smoke test.

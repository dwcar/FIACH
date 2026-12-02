# FIACH processing-steps viewer

`fiach_processing_steps_viewer` plays the original data, FIACH-filtered data,
and a motion-plus-FIACH nuisance-GLM projection in a synchronized three-panel
viewer. The frame slider, axial-slice slider, play button, and crosshair are
linked across the panels. Click a voxel in any image to see its three
timecourses; the lower-right plot shows the per-volume magnitude of the two
processing steps. Use **Show outside mask** to toggle the surrounding image
background.

The viewer supports either one 4-D NIfTI per run or a sequence of 3-D files.
For 3-D sequences, filtered filenames must end in a numeric volume suffix such
as `filt_run_0001.nii`. A single 4-D filtered image is paired with the original
image by removing the `filt_` prefix.

## Requirements and launch

MATLAB and SPM12 or SPM25 must be on the MATLAB path. From the FIACH package
root, initialize the package and run the viewer with an explicit run folder:

```matlab
setup_fiach('SPMRoot', 'C:\path\to\spm')
runFolder = 'C:\data\subject01\func';
result = fiach_processing_steps_viewer('RunFolder', runFolder);
```

You can also set MATLAB's current folder to the run folder and call:

```matlab
fiach_processing_steps_viewer
```

If the current folder contains `filt_*.nii` files, it is used automatically.
Otherwise, an interactive session opens a folder picker. In a non-graphical
MATLAB session, supply `RunFolder` explicitly.

## Required run files

The run folder must contain:

- The original functional image and its FIACH output (`filt_<name>.nii`) for a
  4-D run; or original and filtered 3-D files with matching numeric volume
  suffixes.
- One six-column motion file named `rp_*.txt`. If there is more than one such
  file in the folder, pass its path using the `MotionFile` option.
- FIACH's `noise_basis6.txt` file.
- A processing mask at `<runFolder>_fiach_diagnostics/mask.nii`, unless a
  different diagnostics folder is supplied.

The original and filtered images must have the same dimensions, affine, and
number of frames. The motion file and FIACH regressors must each have one row
per frame. The mask must align with the functional image grid.

## Generated files

By default, results are written to `<runFolder>/glm_cleaned`:

- `glm_filt_<name>.nii`: nuisance-GLM data; it is one 4-D image for a 4-D run,
  or one image per volume for a 3-D sequence.
- `glm_nuisance_design.csv`: the six motion parameters and six FIACH PCA
  regressors used by the projection.
- `processing_step_metrics.csv` and `processing_step_summary.txt`: per-volume
  effects and summary metrics.
- `processing_step_volume_effects.png`: a static plot of the per-volume
  changes.

Existing GLM image files are reused by default. Set `OverwriteGLM` to `true`
to replace them. To generate the files without opening the interactive viewer,
set `OpenViewer` to `false`.

## Options

The common optional inputs are:

```matlab
result = fiach_processing_steps_viewer( ...
    'RunFolder', runFolder, ...
    'MotionFile', fullfile(runFolder, 'rp_run.txt'), ...
    'Diagnostics', [runFolder '_fiach_diagnostics'], ...
    'RegressorFile', fullfile(runFolder, 'noise_basis6.txt'), ...
    'OutputFolder', fullfile(runFolder, 'glm_cleaned'), ...
    'FrameRate', 6, ...
    'OverwriteGLM', false, ...
    'OpenViewer', true);
```

`Diagnostics`, `RegressorFile`, and `OutputFolder` are inferred from the run
folder when omitted. `FrameRate` controls movie playback speed.

## What the GLM panel represents

The tool mean-centres the six motion regressors and the last six columns of
`noise_basis6.txt`, forms an orthonormal basis for their non-redundant span,
and projects the FIACH-interpolated timecourse away from that nuisance space:

```text
cleaned = filtered - Q * (Q' * filtered)
```

The voxel's temporal mean is retained. This is a visualization of an
additional nuisance projection, not a full task GLM and not a guarantee of
artifact-free data; task regressors are not included in this model.

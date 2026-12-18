# EEG sleep spindle detection using EMD

University group project for **Procesamiento avanzado de señales biomédicas**, Universitat Politècnica de València (UPV), Practical Assignment 3.

**Authors:** Adriana Almenar Portell, Marco Baruffaldi, Paula Cebriá García-Abadillo and Elisa Sáez García.

MATLAB analysis of sleep EEG using **empirical mode decomposition (EMD)**, spindle-template matching and comparison with expert annotations. The coursework uses recordings from the **DREAMS Sleep Spindles Database**; the final presentation focuses on excerpts 1 and 2.

## Processing workflow

1. Read the selected EEG excerpt, its sleep-stage hypnogram and annotations from two experts.
2. Restrict expert events to their common annotation interval and construct an overlap-based consensus reference.
3. Apply EMD and characterize IMF frequencies through the Hilbert transform, using the **11–16 Hz sigma band** to motivate spindle analysis.
4. Inspect IMF1 and compare local IMF envelopes with a sigma-band reference around selected N2 events.
5. Select a spindle template from a consensus event and scan IMF1 using normalized sliding correlation.
6. Detect correlation peaks above **0.8**, with minimum spacing determined by the selected template length.
7. Compare detected events with each expert and the consensus, reporting TP, FP, FN, precision, recall and F1 using the original overlap-based comparison function.

The saved configuration selects **excerpt 1** and **consensus template event 21**. These are configurable coursework choices, rather than a template-independent detector.

## Coursework findings

The [final presentation](presentation/Sleep_spindle_final.pptx) describes a conservative detector, with precision higher than sensitivity, and emphasizes the importance of manual template selection. It also discusses how expert consensus affects the reference and the role of EMD in isolating spindle oscillations while retaining their local properties.

The presentation includes the coursework methods, figures and results.

## Contents

```text
patron_marco.m       Main MATLAB script and local event-comparison function
data/README.md       Required external inputs and file formats
presentation/        Original final coursework presentation (28 slides)
```

The necessary project helper, `compare_spindle_events`, is already included as a local function in the main script. 

## Run

Requirements: **MATLAB**, **Signal Processing Toolbox** (`emd`, `hilbert`, `bandpass`, `findpeaks`, `xcorr`) and **Statistics and Machine Learning Toolbox** for `corr`.

1. Place the appropriate locally held inputs in `data/`, following [the input guide](data/README.md).
2. Open the repository in MATLAB and run:

```matlab
patron_marco
```

3. To analyze another excerpt, edit `n_sig` near the top of the script and review the template index `patron` before running. The selected consensus must contain that template event.

The script displays EEG/hypnogram and IMF figures, performs template matching, and prints an event-comparison table. It reports a clear missing-input message if the required local files are absent.

## Implementation and data

`patron_marco.m` is the script version of the `patron_marco.mlx` analysis, with input paths relative to `data/` and checks for missing files. It contains the template-matching pipeline, IMF inspection and event comparison.

EEG traces, hypnograms, expert annotations, automatic-detection reference files and cached MATLAB outputs are external inputs. The PowerPoint contains the coursework figures and results. Reproducing the analysis requires the corresponding input files.

Original group materials retain their authorship. No redistribution license is asserted for the original coursework or database.

# External inputs

No EEG recordings, hypnograms or event-annotation files are included in this repository. Obtain the appropriate DREAMS Sleep Spindles Database inputs independently under their applicable terms and place them in this directory.

For the default `n_sig = 1`, the main script expects:

```text
data/excerpt1.txt
data/Hypnogram_excerpt1.txt
data/Visual_scoring1_excerpt1.txt
data/Visual_scoring2_excerpt1.txt
```

- **EEG:** one amplitude value per sample. The recovered text inputs use a decimal comma; the script converts commas to decimal points when reading.
- **Hypnogram:** a header line followed by one sleep-stage value per 5-second epoch.
- **Expert annotations:** a header line followed by two columns, event onset and duration in seconds. The script converts these to start/end intervals.

The sampling-frequency vector in the recovered code is `[100 200 50 200 200 200 200 200]` Hz for excerpts 1–8. Select the corresponding `n_sig` and confirm that all four files exist. Both expert files are required by this implementation.

Template selection is manual: `patron = 21` indexes an event in the consensus reference. Review this index for any new recording; it is not guaranteed to be valid or representative for arbitrary input data.

The dataset's supplied `Automatic_detection_excerpt*.txt` files are not required by the main implementation. `.gitignore` keeps local recordings and common derived-data formats out of commits.

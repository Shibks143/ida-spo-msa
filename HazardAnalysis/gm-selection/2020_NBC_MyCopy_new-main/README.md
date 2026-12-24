# Ground Motion Selection for RC Buildings in Guwahati, India

*Maintained by Shivakumar K S, IIT Madras*

This folder is used to select and format ground motion records for nonlinear dynamic analysis (IDA and MSA) of reinforced concrete buildings in Guwahati. Records are selected in MATLAB from the NGA-West2 database to match a conditional spectrum at the fundamental period of each building, T1.

The hazard comes from probabilistic seismic hazard analysis (PSHA) results supplied by Prof. Raghukanth's group. **No hazard analysis is run here, and OpenQuake is not needed.**

The code is adapted from the NBCC 2020 ground motion selection tool by Prakash Singh Badal and Solomon Tesfamariam. See [Credits](#credits).

## Workflow

```
PSHA hazard curves (Input from Raghukanth)
        |   Sa(T1) at a 2475-year return period, with soil amplification
        v
Inputs_<buildingID>_Unscaled_Guw.xlsx
        |   T1, Sa(T1), M, R, Vs30, record filters
        v
NBCC_GroundMotionSelectionAPP (GMSelection_NGA_KiK_mixed)
        |   epsilon_bar -> conditional spectrum -> 30 records with scale factors
        v
Download the records by RSN from the NGA-West2 website
        v
NBCC_RecordFormattingAPP (GMSelection_format)
        |   time histories and response spectra
        v
OpenSeesProcessingFiles\EQs and OpenSeesProcessingFiles\EQ_Spectra_Saved
        v
IDA / MSA
```

## Folders

### Used in this research

| Folder | Purpose |
|---|---|
| `Input from Raghukanth` | PSHA hazard curves for Guwahati and Delhi, and scripts for hazard curves, uniform hazard spectra and Sa(T1) |
| `GMSelection_NGA_KiK_mixed` | Ground motion selection app, input files and selection results |
| `GMM` | Ground motion models used to calculate epsilon_bar |
| `Database` | NGA-West2 and KiK-net metadata (`.mat` files) |
| `GMSelection_format` | App that formats downloaded records and calculates their response spectra |

### From the original tool, not used here (moved to `_superseded`)

| Folder | Original purpose |
|---|---|
| `AllOpenQuakeOutputs` | Example OpenQuake output |
| `NRCan_Hazard_analysisTools` | OpenQuake source models for Canada |
| `NRCan_ProcessPSHA` | Deaggregation of OpenQuake results |
| `NBCC2020_OfficialResults` | Official NBCC 2020 hazard results |
| `NBCC2020_queryAPI` | Query of the NBCC 2020 hazard web service |
| `GMSelection_DownloadData` | Download of KiK-net records (only needed if KiK-net is selected) |
| `_images` | Figure for the original README |

## Requirements

- MATLAB with the Statistics and Machine Learning Toolbox
- `NGA_W2_meta_data.mat` in the `Database` folder
- An account on the [NGA-West2 website](https://ngawest2.berkeley.edu) to download records

## Step 1: Get the hazard

Work in `Input from Raghukanth`.

1. `hazard_20260818.m` reads the PSHA hazard curves, multiplies the intensity values by the site amplification factor, and saves `hazard_20260818.mat`. Guwahati is taken as **alluvium, with a factor of 1.85**.
2. `masterDriver_PlotHazardCurvesTwoLocDiffT1.m` plots the hazard curves and uniform hazard spectra.
3. `findHazValRaghukanth20260818_v4.m` interpolates the hazard curve at T1. Sa(T1) is read from it at a return period of 2475 years.

Sa(T1) already includes soil amplification. **Do not apply the 1.85 factor again** to the scale factors or in later risk calculations.

## Step 2: Prepare the input file

There is one Excel file per building in `GMSelection_NGA_KiK_mixed`, named `Inputs_<buildingID>_Unscaled_Guw.xlsx`.

| Building ID | T1 (s) | Sa(T1) (g) | M | R (km) | Period range (s) |
|---|---|---|---|---|---|
| 35053 | 1.56 | 0.68 | 7.82 | 100.1 | 0.234 - 3.12 |
| 35083 | 2.37 | 0.41 | 7.86 | 100.8 | 0.25 - 4.74 |
| 35123 | 3.33 | 0.27 | 7.88 | 100.7 | 0.25 - 6.66 |
| 46053 | 1.36 | 0.80 | 7.82 | 100.1 | 0.204 - 2.72 |
| 46083 | 1.98 | 0.50 | 7.83 | 103.0 | 0.25 - 3.96 |
| 46123 | 2.74 | 0.34 | 7.86 | 101.8 | 0.25 - 5.48 |

M and R are the target magnitude and rupture distance from deaggregation.

These inputs are the same for all six buildings:

| Input | Value |
|---|---|
| Location | Guwahati (26.17 N, 91.77 E) |
| Site Vs30 | 300 m/s |
| Tectonic type | Interface/Subduction |
| Ground motion model | BCH16 (BC Hydro) |
| Database | NGA-West2 |
| Number of records | 30 |
| Magnitude filter | M ± 1.5 |
| Minimum distance (Rjb) | 20 km |
| Record Vs30 filter | 180 - 360 m/s |
| Maximum scale factor | 5 |

## Step 3: Select the records

1. In MATLAB, set the current folder to `GMSelection_NGA_KiK_mixed`.
2. Open `NBCC_GroundMotionSelectionAPP.mlapp`.
3. Enter the Excel file name and click **Read Table**.
4. Check the values and the results directory name. Select **CMS** and **Mean + COV** as the target.
5. Click **Select Ground Motion Records**.

If you edited any `.m` file, close the app, run the line below, and reopen the app. Otherwise MATLAB may use the old version.

```matlab
clear functions; rehash
```

### Selection settings

| Setting | Value | File |
|---|---|---|
| `maxRecordsPerEvent` | 6 | `step3_Select_GMs_Baker_NGA_KiK.m` |
| `weights` (mean, sigma) | [1.0 5.0] | `masterFunctionForApp_v3.m` |
| `nLoop` | 2 | `masterFunctionForApp_v3.m` |
| `penalty` | 0 | `masterFunctionForApp_v3.m` |
| `seedValue` | 0 | `masterFunctionForApp_v3.m` |

- `maxRecordsPerEvent` limits the records taken from any one earthquake, so that a single event such as Chi-Chi does not dominate the suite. Use `Inf` for no limit.
- With `seedValue = 0`, a repeated run can give a slightly different suite. Use a non-zero value for a repeatable one.

### Main scripts

| File | Purpose |
|---|---|
| `masterFunctionForApp_v3.m` | Runs all steps when the app button is clicked |
| `step2_compareMeanValsAndFindEps_v2.m` | Calculates epsilon_bar for each ground motion model |
| `step3_Select_GMs_Baker_NGA_KiK.m` | Builds the target spectrum and selects the records |
| `step3a_baker_jayaram_correlation.m` | Correlation of spectral accelerations between periods |
| `step3b_sks_figureFormat.m` | Figure fonts and layout |
| `step3b_sks_figureExport.m` | Saves figures as .fig, .eps, .png, .tiff and .emf |
| `step10a_plotPSaRecordsCombined.m` | Summary plot of the record spectra |
| `step10b_plotMeanSigmaCombined.m` | Summary plots of median and sigma |

### Output

Each run creates two folders. For building 35053 they are:

| Folder | Contents |
|---|---|
| `Results_30GM_1p56_BCH16_SF5_Guw_Interface_Subduction` | Record list, epsilon_bar table and six figures |
| `Summary_30GM_1p56_BCH16_SF5_Guw` | Copy of the record list and three summary figures |

- `30GM_1p56_BCH16_SF5_Guw.dat` lists the record sequence numbers (RSN) and scale factors (SF).
- `epsilon_bar_30GM_1p56_BCH16_SF5_Guw.dat` lists epsilon_bar for all the ground motion models compared.
- The name gives the number of records, T1 (`1p56` = 1.56 s), ground motion model, maximum scale factor and site.

**A new run with the same name overwrites the old results.** Rename or copy the folders you want to keep.

### Checks after each run

- The selected median follows the target, especially near T1.
- The selected sigma is close to the target.
- Few scale factors are near the limit of 5.
- The command window shows no "No good matches found" warning. If it does, too few records pass the filters.

## Step 4: Download and format the records

1. Download the selected RSNs, **unscaled**, from the [NGA-West2 website](https://ngawest2.berkeley.edu).
2. Extract the `.AT2` files into a new folder inside `GMSelection_format`.
3. Open `NBCC_RecordFormattingAPP.mlapp` in that folder and format the records. The app uses the two horizontal components and skips the vertical one.
4. If a record does not start near zero acceleration, correct it with `fun_correctTimeHistoryForNonZeroBeginning.m`. Its record list and folder path must be edited first.

For each horizontal component, the app writes:

| File | Contents |
|---|---|
| `SortedEQFile_(<ID>).txt` | Acceleration time history |
| `DtFile_(<ID>).txt` | Time step |
| `NumPointsFile_(<ID>).txt` | Number of points |
| `SaEQSpectrum_EQ_<ID>.mat` | Response spectra for periods of 0.01 - 10 s and damping of 2 - 30% |

`<ID>` is the earthquake number followed by 1 or 2 for the component.

## Step 5: Use the records in IDA and MSA

Copy the formatted files to these folders in the main `ida-spo-msa` directory:

- Time histories: `OpenSeesProcessingFiles\EQs`
- Response spectra: `OpenSeesProcessingFiles\EQ_Spectra_Saved`

## Known limitations

- The PSHA uses several ground motion models, but the target spectrum here uses BCH16 alone. The epsilon_bar values are therefore not the same as the mean epsilon of the PSHA.
- epsilon_bar is high (about 2.7 - 3.0) for all six buildings.
- The records come from NGA-West2, which covers shallow crustal earthquakes, while the target is a subduction event.
- The selected median is above the target at the shortest periods and at about 2 T1.

## Credits

The original tool, *Seismic Hazard and Ground Motion Selection Tool as per 2020-NBC-Canadian-Seismic-Hazard*, was developed by:

- Prakash Singh Badal, University of California, Davis
- Solomon Tesfamariam, University of Waterloo

Changes made for this research include Guwahati hazard input, a limit on records per earthquake, saving of the epsilon_bar table, and new figure formatting and export.

## References

- Abrahamson, N., Gregor, N., and Addo, K. (2016). BC Hydro ground motion prediction equations for subduction earthquakes. *Earthquake Spectra*, 32(1), 23-44.
- Baker, J. W., and Jayaram, N. (2008). Correlation of spectral acceleration values from NGA ground motion models. *Earthquake Spectra*, 24(1), 299-317.
- Jayaram, N., Lin, T., and Baker, J. W. (2011). A computationally efficient ground-motion selection algorithm for matching a target response spectrum mean and variance. *Earthquake Spectra*, 27(3), 797-815.
- Raghukanth et al. (2024). Draft Earthquake Zone Map of India. Source of the site amplification factors.
- [NGA-West2 ground motion database](https://ngawest2.berkeley.edu), Pacific Earthquake Engineering Research Center.

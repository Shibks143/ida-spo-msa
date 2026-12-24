```text
------×---------------×---------------×---------------×-------------×------

------------- DATABASE INCLUDES NGA-WEST2 AND KiK-NET -------------

------×---------------×---------------×---------------×-------------×------
```

# Formatting ground motion records for OpenSees

Turns the records downloaded from PEER NGA-West2 into OpenSees input files for
IDA / MSA. Records are selected first in `GMSelection_NGA_KiK_mixed`.

Example:

| Building | T1 (s) | PEER download | Start ID | Component IDs |
|---|---|---|---|---|
| 35053 | 1.56 | UnscaledAccRecord18511 | 6101 | 61011-61302 |

Use a different start ID for each building (6101, 6201, 6301, ...).

## Steps

1. **Get the RSNs** of the building from its results file in `GMSelection_NGA_KiK_mixed`,
   e.g. `Results_30GM_1p56_BCH16_SF5_Guw_Interface_Subduction\30GM_1p56_BCH16_SF5_Guw.dat`.
   Enter the 30 RSNs on the PEER NGA-West2 website and **download** the records with no scaling.
   
2. **Extract** the zip into its own folder, directly inside `GMSelection_format`.

3. **Format** the records with `NBCC_RecordFormattingAPP.mlapp`:
   - Raw records directory: the extracted folder name
   - Format: 3 files/record (.txt for dt, N, ag) + EqInfo file (.m)
   - Start %i from: the start ID of the building
   - Save Response Spectra: on
   
4. **Move** the zip, raw, formatted and spectra folders into the building folder, e.g. `35053`.

5. **Check** that there are 60 components and that the RSNs in`defineEQInfoForMATLAB.m` match the selected list.

6. **Curtail** the records with `utlities\prak_util_MULTIPLE_OPTIONS_v3_ubco.m`,
   section `9.curtailGroundMotionBasedOnPGA`. Set the component IDs (`eqLIST`), the
   input folder and the output folder (`..._curtailed`). Then copy the `DtFile` files
   to the output folder, because the code does not save them.
   
7. **Copy** the curtailed `.txt` files to `OpenSeesProcessingFiles\EQs`, and the
   spectra `.mat` files to `OpenSeesProcessingFiles\EQ_Spectra_Saved`.
   
8. **Update** the building, T1 and record IDs in `psb_MasterDriver_RunNProcDynAna.m`, then run IDA / MSA.

## Notes

- The app can also format KiK-net records, but this research uses only NGA-West2.
- Component ID = 10 x record ID + direction (1 or 2), e.g. 61011 and 61012.
- IDs 120111-121712 are the FEMA P-695 / ATC-63 records. Do not reuse them.


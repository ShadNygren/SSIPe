# SSIPe
SSIPe is a method to calculate binding free-energy changes (ΔΔ<i>G</i><sub>bind</sub>) of protein-protein interactions (PPIs) upon mutations at protein-protein interface. Starting from a PPI complex structure, SSPIe first generates multple structure and sequence alignments from non-redundant interface library (NIL) and STRING databases separately. The structural and sequence profiles are then combined with the physical energy function EvoEF to predict the impact of the mutations on PPI binding free energies. SSIPe can be used to guide the designing and engineering of protein-protein interactions with enhanced binding affinity, and/or for understanding the roles of disease-related mutations associated with protein-protein interactions.

Due to the restriction of uploading large files (> 25 Mb per file), only the source code, binaries and training and test sets are uploaded to this repository. The NIL and STRING databases, which are 1.1 Gb and 2.4 Gb respectively, cannot be uploaded, but they can be found at https://zhanggroup.org/SSIPe/download/. The source code and training/test data are also provided in our website. After the two libraries (NIL and STRING) are downloaded from the website, they can be unzipped and put into the directory /bin/ssip. Alternatively, users can download the whole package (source code + databases) from https://zenodo.org/records/17364388.

# SSIPe server and standalone program
The SSIPe webserver is available at https://zhanggroup.org/SSIPe/. The SSIPe standalone program is available at https://zenodo.org/records/17364388. Please can contact Dr. Xiaoqiang Huang (xiaoqiah@umich.edu or xiaoqiah@outlook.com) to report any issues.

# Run the SSIPe standalone program
Note that SSIPe can only run in a Linux environment. Users can download the program and libraries which are mentioned above and directly run the run_SSIPe.pl script following the instructions in example/README. The results will be printed out in result.txt. Before running the program, the user should check if some of the external binaries are executable. Specifically, the user should check:<br>
bin/evoef/EvoEF/src/EvoEF<br>
bin/extint/extint<br>
bin/ssip/ialign/extint<br>
bin/ssip/ialign/IS-align<br>
bin/ssip/ncbi-blast-2.7.1+/bin/psiblast<br>
bin/ssip/ncbi-blast-2.7.1+/bin/makeblastdb<br>
bin/ssip/seqalign/build_cpx_alignment<br>
bin/ssip/seqalign/PDB2FAS<br>
bin/ssip/SSIPserver/SSIP<br>
Due to size restriction, the psibalst and makeblastad program are uploaded as zipped file (.zip), the user can unzip them into the same directory. For the other programs, the user may need to use 'chmod +x' to make the other binaries executable or if neccessary, the user can recompile and build the binaries. For recompiling EvoEF, the user can go to the bin/evoef/EvoEF/src/ directory and run 'g++ -O3 -o EvoEF \*.cpp' to rebuild EvoEF. For recompiling SSIP, the user can go to the bin/ssip/SSIPserver/ and run 'g++ -O3 -o SSIP src/\*.cpp' to rebuild SSIP.

# Reference

Huang X, Zheng W, Pearce R, Zhang Y. SSIPe: accurately estimating protein-protein binding affinity change upon mutations using evolutionary profiles in combination with an optimized physical energy function. Bioinformatics (2020) 36:2429-2437.

---

# Modernized Fork (main branch)

This fork is maintained by Shad Nygren, Virtual Hipster Corporation. The `master` branch tracks the [upstream repository](https://github.com/tommyhuangthu/SSIPe) by Xiaoqiang Huang et al. The `main` branch contains modernization updates described below.

## Branch Strategy

- **`master`** — Tracks the original upstream repository. No modifications. Can pull upstream changes directly.
- **`main`** — Modernized version with Python 3 support, extracted BLAST binaries, and an enhanced wrapper script. This is the default branch.

## Changes in `main` branch

### Python 3 Migration
All 12 Python scripts have been ported from Python 2 to Python 3:
- Updated shebangs from `python` to `python3`
- Replaced deprecated `'rU'` file mode with `'r'` (removed in Python 3.11)
- Converted `print` statements to `print()` function calls
- Converted `print >>sys.stderr` to `print(..., file=sys.stderr)`
- Fixed octal literal `0111` to `0o111`
- Fixed relative import in `jobsubmit.py` (`from .configure import`)
- Added `.decode()` for subprocess stdout (bytes in Python 3)
- Used raw strings for regex patterns to avoid `SyntaxWarning` in Python 3.12+

### BLAST Binaries Extracted
The `psiblast` and `makeblastdb` binaries (NCBI BLAST 2.7.1+) have been extracted from their zip archives and are ready to use without manual unzipping. Both are 64-bit ELF executables under 100 MB.

### Enhanced Wrapper Script (`run_SSIPe_v2.pl`)
A new wrapper script that extends the original `run_SSIPe.pl` with:
- **`-split A,B`** parameter — Specifies which chains define the protein-protein interface for iAlign structural alignment, while keeping the full multi-chain PDB for EvoEF energy calculations.
- **`-isscore 0.3`** parameter — Controls the IS-score cutoff for interface similarity (default: 0.5).
- **Short path workaround** — Automatically copies the SSIPe installation to `/tmp/sp/` to work around a path length limitation in the 32-bit IS-align binary (crashes when absolute paths exceed ~80 characters).

### Housekeeping
- Added `.gitignore` (excludes `__pycache__/`, `*.pyc`, NIL/STRING databases, editor artifacts)
- Removed tracked `.pyc` bytecode files

## Known Limitations

- **IS-align is a 32-bit binary** — Requires `libc6-i386`, `lib32stdc++6`, `lib32gcc-s1` on 64-bit Linux systems. Crashes if file paths exceed ~80 characters (use `run_SSIPe_v2.pl` or short paths as a workaround).
- **NIL and STRING databases** are too large for Git — Download from https://zhanggroup.org/SSIPe/download/ or https://zenodo.org/records/17364388 and place in `bin/ssip/NIL/` and `bin/ssip/STRING/`.
- **BLAST version** — Ships with NCBI BLAST 2.7.1+ (2018). Compatible with current STRING/NIL database formats.

## Modernized By

Shad Nygren, Virtual Hipster Corporation (2026)

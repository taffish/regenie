# regenie

`regenie` packages REGENIE v4.1.3.1 for TAFFISH.

Package identity:

- name: `regenie`
- command: `taf-regenie`
- kind: `tool`
- version: `4.1.3.1-r1`
- image: `ghcr.io/taffish/regenie:4.1.3.1-r1`
- license: Apache-2.0 for TAFFISH packaging
- upstream tag: `v4.1.3.1`
- upstream runtime: `v4.1.3.1.gz`
- upstream: <https://rgcgithub.github.io/regenie/>

## What This App Packages

This app builds the native REGENIE command-line program from the checksum-pinned
upstream `v4.1.3.1` tag. REGENIE uses a two-step whole-genome regression approach
for scalable genotype-phenotype association analyses.

Upstream 4.1.3.1 changes build rules only: macOS helper libraries no longer
force x86_64 flags on ARM, and Fortran library builds correctly default to
gfortran while respecting an explicitly selected compiler. The
[official comparison](https://github.com/rgcgithub/regenie/compare/v4.1.3...v4.1.3.1)
contains no statistical algorithm changes. TAFFISH does not modify REGENIE's
statistical source; the Linux build profile remains unchanged.

The build enables four upstream compile-time capabilities: OpenMP, OpenBLAS,
Boost IOStreams gzip support, and HTSlib-backed REMETA LD-matrix output. The
container therefore reports `v4.1.3.1.gz`; the `.gz` suffix is upstream's marker
for a gzip-enabled build, not a different REGENIE release.

## Scope

This app supports the public REGENIE CLI surface, including:

- Step 1 whole-genome regression and Step 2 association testing.
- quantitative, binary, count, ordinal, and time-to-event traits.
- BGEN, PLINK BED/BIM/FAM, and PLINK 2 PGEN/PVAR/PSAM genotype inputs.
- Firth and SPA corrections for binary-trait testing.
- burden, SBAT, SKAT/SKATO, ACATV/ACATO, and related gene/region tests.
- gene-environment or gene-gene interactions and conditional analyses.
- LD/correlation calculation, multi-trait modes, and HTP output.
- HTSlib-backed `--remeta-save-ld` output for downstream REMETA workflows.
- gzip-compressed phenotype/covariate input and selected gzip output paths.

This app does not package:

- PLINK/PLINK2, QCTOOL, BCFtools, bgenix, GCTA, BOLT-LMM, SAIGE, or fastGWA.
- REMETA as a separate executable; REGENIE only writes its supported inputs.
- reference panels, genotype cohorts, phenotype/covariate tables, or databases.
- the paper-reproduction scripts and their large external toolchain.
- an R runtime or the optional `rplot` plotting helper.

## Container Contents

- `regenie`: the default upstream executable and supported user interface.
- `regenie-smoke`: an internal packaging-validation helper used by the Hub
  smoke tests; it is not a supported scientific-analysis interface.
- `/opt/regenie/share/regenie/example/`: upstream's small example dataset.
- `/opt/regenie/share/regenie/scripts/parseLD.r`: upstream reference function
  for reading binary `.corr` files; R itself is not bundled.
- `/opt/regenie/share/doc/regenie/`: upstream README, release log, version, and
  checksum-pinned source provenance.
- `/opt/regenie/share/licenses/regenie/`: REGENIE, BGEN, HTSlib, and retained
  bundled-component license notices.
- Debian runtime libraries for OpenBLAS/LAPACK, OpenMP, Boost IOStreams,
  HTSlib's linked compression/crypto stack, zlib, and the Fortran runtime.

The REGENIE program does not shell out to PLINK, R, Python, or download tools.
Programs named in upstream preprocessing recommendations are separate workflow
tools and are not hidden runtime dependencies of this app.

## Installation

```sh
taf install regenie 4.1.3.1-r1
```

## Usage

Access upstream help and runtime identity:

```sh
taf-regenie -- --help
taf-regenie -- --version
```

Run Step 1 with a PLINK binary dataset:

```sh
mkdir -p results scratch
taf-regenie -- \
  --step 1 \
  --bed cohort \
  --phenoFile phenotypes.tsv \
  --covarFile covariates.tsv \
  --bsize 1000 \
  --lowmem --lowmem-prefix scratch/regenie \
  --out results/step1
```

Run Step 2 on BGEN data using Step 1 predictions:

```sh
taf-regenie -- \
  --step 2 \
  --bgen imputed.bgen \
  --sample imputed.sample \
  --phenoFile phenotypes.tsv \
  --covarFile covariates.tsv \
  --pred results/step1_pred.list \
  --bsize 400 \
  --out results/step2
```

For binary traits, first run Step 1 with `--bt` and the same phenotype/covariate
definitions. Then use approximate Firth fallback in Step 2:

```sh
taf-regenie -- \
  --step 2 --bgen imputed.bgen --sample imputed.sample \
  --phenoFile binary.tsv --covarFile covariates.tsv \
  --pred results/step1_pred.list --bt \
  --firth --approx --pThresh 0.01 --bsize 400 \
  --out results/binary
```

Use PGEN input without Step 1 predictions when that scientific model is
intentional:

```sh
taf-regenie -- \
  --step 2 --pgen cohort --phenoFile phenotypes.tsv \
  --ignore-pred --bsize 400 --out results/marginal
```

## Backend Usage and Capability Matrix

The app adds no GPU/device/network flags. Select an available backend:

```sh
TAFFISH_CONTAINER_BACKEND=docker taf-regenie -- --version
TAFFISH_CONTAINER_BACKEND=podman taf-regenie -- --version
TAFFISH_CONTAINER_BACKEND=apptainer taf-regenie -- --version
```

Both Linux architectures are native builds, not amd64 emulation on arm64.
Apptainer requires Linux and an architecture-matched image; macOS users should
use Docker/Podman or SSH to Linux. The ordinary working directory is mounted
for input/output. To reuse a readonly cohort outside it:

| Backend | Optional site-specific input mount |
| --- | --- |
| Docker | `TAFFISH_DOCKER_RUN_ARGS='-v /site/study:/inputs:ro'` |
| Podman | `TAFFISH_PODMAN_RUN_ARGS='-v /site/study:/inputs:ro'` |
| Apptainer | `TAFFISH_APPTAINER_RUN_ARGS='--bind /site/study:/inputs:ro'` |

Set the corresponding variable together with the backend selector, then use
`--bed /inputs/cohort`, `--phenoFile /inputs/phenotypes.tsv`, etc. Write output
and low-memory scratch under your own working directory, not `/inputs`.
Site permissions must permit traversal/read access without exposing restricted
study data to unauthorized users. Prediction lists contain paths, not embedded
models: keep their referenced LOCO files accessible at the recorded paths.
Cross-backend sharing does not rewrite those paths. No shared cache is required.

## Command Mode

The default command is `regenie`. Because REGENIE options begin with `-`, the
recommended form is `taf-regenie -- ...`. Automatic command mode remains
available for explicitly invoking the packaged executable:

```sh
taf-regenie regenie --help
```

For paths containing spaces, preserve shell-level quotes, e.g.
`--phenoFile "'phenotype table.tsv'"`; paths without spaces are simplest.

The internal `regenie-smoke` helper is reserved for package validation and is
not a supported user-analysis command.

## Inputs

| Input | Meaning | Notes |
| --- | --- | --- |
| `.bed/.bim/.fam` | PLINK 1 binary genotype set | Pass the shared prefix to `--bed` |
| `.pgen/.pvar/.psam` | PLINK 2 genotype set | Pass the shared prefix to `--pgen` |
| `.bgen` plus optional `.sample/.bgi` | BGEN genotype data | Pass files with `--bgen`, `--sample`, and `--bgi` |
| phenotype table | trait values | Required through `--phenoFile` for normal analyses |
| covariate table | continuous/categorical covariates | Optional through `--covarFile` |
| Step 1 prediction list and LOCO files | whole-genome predictions | Normally required by Step 2 through `--pred` |
| set/annotation/mask files | gene-based test definitions | Used by burden, SKAT/SKATO, and ACAT modes |

The input paths and output prefix must be visible inside the TAFFISH working
directory or through the backend's normal mount rules. REGENIE expects matching
sample identifiers and applies strict format checks; it does not perform cohort
QC or genotype conversion for the user.

## Output Notes

Step 1 commonly writes `<out>_pred.list`, phenotype-specific `.loco` prediction
files, and `<out>.log`. Step 2 writes phenotype-specific `.regenie` association
tables and a log. Optional modes can additionally produce masks, HTP-formatted
statistics, `.corr` LD matrices, sample/variant lists, and REMETA `.rg.ld` plus
`.rg.ld.idx.gz` files.

Use an explicit fresh output directory and ensure the parent exists. Reusing
an output prefix can overwrite files; this app does not add an overwrite guard. `--lowmem`
requires writable temporary storage; on cohort-scale runs, place
`--lowmem-prefix` on storage with enough capacity.

## Resources, Databases, and Platform

No database, reference genome, or cohort is downloaded at runtime. The upstream
small example dataset is included only for smoke tests and learning; it is not a
scientific reference resource.

Resource classification was repeated for 4.1.3.1: genotype/phenotype/covariate
tables, annotations and prediction lists are project-specific inputs or derived
outputs. REGENIE has no model/database downloader, resource catalog or implicit
pretrained-model fallback. `--pred` consumes study-derived Step 1 predictions;
it is not a request to install a universal model. Automatic personal/system
resource installation is therefore N/A, while readonly project-input sharing
remains available through the explicit binds above. Do not download or share
human cohort data without the relevant study authorization.

The image builds natively from source for `linux/amd64` and `linux/arm64`.
Compilation uses portable compiler defaults rather than host-specific `-march`
flags. OpenMP thread count is controlled through `--threads`; memory and scratch
requirements depend strongly on sample count, marker count, block size, trait
count, and whether `--lowmem` is used.

## GUI and Ecosystem Boundary

Upstream provides a native command-line program, documentation site, source
scripts, and links to separate command-line projects such as REMETA. It has no
official GUI, browser service, desktop entry point, package GUI extra, or plugin
runtime to expose here. We examined 4.1.3.1 CMake install targets, the official
installation/options pages and the scripts tree: CMake installs only `regenie`.
The optional `scripts/rplot` is an Rscript batch LO(V)O plot post-processor,
not a GUI entry point and not called by the REGENIE executable. It can be run
separately in an appropriate R environment with its declared dependencies;
the app does not advertise that post-processing stack as included.
The documentation website is not a runtime web UI.

The official paper-analysis scripts invoke a broader external genomics stack;
they reproduce research comparisons and are not part of the REGENIE executable
contract. The retained `parseLD.r` is a reference post-processing function, not
a hidden call made by `regenie`.

## Troubleshooting

- If Step 1 rejects low-variance variants, perform appropriate QC upstream and
  pass the retained variant list with `--extract`.
- If Step 2 cannot find predictions, verify that the paths inside the
  `_pred.list` file are valid in the current mounted working directory.
- If binary-trait models fail to converge, follow upstream guidance for sample
  size, LOOCV, allele-frequency filters, and null/Firth iteration controls.
- For large runs, reduce `--bsize`, use `--lowmem`, and provide fast scratch
  storage rather than treating the tiny smoke dataset as a sizing guide.

## Reproducibility

- upstream repository: <https://github.com/rgcgithub/regenie>
- upstream documentation: <https://rgcgithub.github.io/regenie/>
- upstream tag: `v4.1.3.1`
- upstream commit: `65ec67f7382bb8c869ced0e7f1ca0857e7484225`
- source archive:
  `https://github.com/rgcgithub/regenie/archive/refs/tags/v4.1.3.1.tar.gz`
- source SHA256:
  `8dacc5b854f73544de0f53219397be92ae85cc5649dd80b1573df9357c3b8bf5`
- BGEN 1.1.7 source SHA256:
  `6476b077af6c8e98e85fd7e09f58cb3fdf143ff91850c984248fd4dc2d74a8c3`
- HTSlib 1.18 source SHA256:
  `f1ab53a593a2320a1bfadf4ef915dae784006c5b5c922c8a8174d7530a9af18f`

BGEN 1.1.7 predates current GCC/libstdc++ releases. After its archive checksum
is verified, the build applies a one-token namespace compatibility correction
in `src/View.cpp` (`std::ios::streampos` to the standard `std::streampos`). It
does not change BGEN data handling or REGENIE analysis logic and is recorded in
the image provenance file.

`v4.1.3.1` is an upstream Git tag. Upstream's GitHub Releases page may still
identify an older release object, so tag watching and the immutable tag archive
are used for this package's source identity.

## Testing

Independent fresh-container smoke cases cover:

- exact tag, commit, source checksum, binary checksum, license, and library closure
- version/help and public analysis-mode markers
- gzip-enabled Step 1 on upstream PLINK BED fixtures
- Step 2 BGEN association testing with Firth approximation
- PGEN input, interaction testing, and LD/correlation output
- gene-based SKAT/HTP output and HTSlib-backed REMETA LD matrices

The 4.1.3.1-r1 candidate passed 154 exact offline checks (combined existence,
13 individual executable probes and eight independent manifest tests on each
of seven backend/rootfs axes), 72 ordinary-user wrapper checks and 20 injected
failure checks. Native arm64 Docker and native amd64 Docker/Podman were tested
with normal and readonly roots. Native amd64 Apptainer used a real readonly SIF
created from the same candidate OCI content. Wrapper checks cover actual host
outputs, readonly cohort/prediction binds, Step 1 to Step 2 reuse, paths with
spaces, invalid inputs and the upstream time-to-event/interaction restriction.
Fault injection verifies the precise failing stage, original exit 42, visible
bounded logs, absence of false success and private scratch cleanup.

Both native-platform and backend evidence axes passed; no backend exception is
used. The arm64/Podman and arm64/Apptainer combinations are **not separately
validated**, not claimed as tested matrix cells. Portable CPU execution and
identical readonly project-input semantics revealed no architecture-specific
backend coupling. Real failures after publication require an immutable
successor; Action/GHCR/Index results are not pre-publication evidence.

Final Docker image sizes are 167,843,997 bytes (arm64) and 167,445,980 bytes
(amd64). Runtime contents occupy about 17–18 MiB under `/opt/regenie`, including
the retained original source/notice archive. Compiler, development sysroot and
build caches remain outside the final stage; apt lists are empty. Necessary
runtime libraries and copyright notices are retained. No additional material
safe slimming was found.

These tiny fixtures validate packaging and representative execution paths. They
do not replace cohort-specific QC, statistical validation, power/calibration
assessment, or production-scale resource testing.

## Development and Release Checks

From the repository root (the canonical Action also uses `context: .`):

```sh
taf check
docker build -f docker/Dockerfile -t ghcr.io/taffish/regenie:4.1.3.1-r1 .
taf build
target/taf-regenie-v4.1.3.1-r1 --help
TAFFISH_CONTAINER_BACKEND=docker target/taf-regenie-v4.1.3.1-r1 -- --version
TAFFISH_CONTAINER_BACKEND=podman target/taf-regenie-v4.1.3.1-r1 -- --version
TAFFISH_CONTAINER_BACKEND=apptainer target/taf-regenie-v4.1.3.1-r1 -- --version
taf publish --build --release --dry-run
```

Each backend must first have the current architecture-matched candidate image
or SIF available. Run `tests/smoke-diagnostics.sh` through `sh -s` inside an
offline readonly candidate container with writable `/tmp`; it injects five
errors and checks stage, exit 42, bounded logs and scratch cleanup. Full exact
manifest tests and actual wrapper binds are separate gates, not replaced by
the version examples. Keep the generated Action unmodified. After validation,
archive/remove generated target artifacts, retaining only `target/.gitkeep`.

## License and Citation

TAFFISH app packaging is Apache-2.0. REGENIE is MIT licensed. BGEN, HTSlib, and
bundled source components retain their own license terms; notices are included
in the image. In particular, pgenlib is LGPL-3.0 and Eigen files carry MPL-2.0
notices; these are not relicensed under MIT or Apache-2.0. The exact upstream
source archive (including bundled library sources and original notices) is
retained as `/opt/regenie/share/licenses/regenie/regenie-source.tar.gz`.
The public Dockerfile and pinned dependency sources document rebuilding and
relinking with modified libraries. Debian copyright and common-license files
are retained under `/usr/share/doc` and `/usr/share/common-licenses`.

If you use REGENIE in research, cite:

Mbatchou J, Barnard L, Backman J, et al. Computationally efficient whole-genome
regression for quantitative and binary traits. *Nature Genetics*.
2021;53:1097-1103. doi: `10.1038/s41588-021-00870-7` (PMID: `34017140`).

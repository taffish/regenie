regenie 4.1.3-r1

Purpose:
  Fit whole-genome predictions (Step 1), then test genotype associations
  (Step 2). Prepare QC-filtered genotype and matching phenotype inputs first.

Usage:
  taf-regenie -- --help
  taf-regenie -- --version
  taf-regenie regenie --helpFull

Typical Step 1 (quantitative traits):
  mkdir -p results scratch
  taf-regenie -- --step 1 --bed cohort \
    --phenoFile phenotypes.tsv --covarFile covariates.tsv \
    --bsize 1000 --threads 4 --lowmem \
    --lowmem-prefix scratch/regenie --out results/step1

Typical Step 2:
  taf-regenie -- --step 2 --bgen imputed.bgen \
    --sample imputed.sample --phenoFile phenotypes.tsv \
    --covarFile covariates.tsv --pred results/step1_pred.list \
    --bsize 400 --threads 4 --out results/step2

Binary traits:
  Use --bt in BOTH steps and the same phenotype/covariate definitions.
  Add --firth --approx --pThresh 0.01 to Step 2 for approximate Firth fallback.
  Use a new --out and --lowmem-prefix for each independent analysis.

Inputs:
  --bed PREFIX       PLINK BED/BIM/FAM set; pass the shared prefix.
  --pgen PREFIX      PLINK 2 PGEN/PVAR/PSAM set.
  --bgen FILE        BGEN; add --sample/--bgi when required by your data.
  --phenoFile FILE   Trait table; identifiers must match genotype FID/IID.
  --covarFile FILE   Optional covariates; specify categorical columns as needed.
  --pred FILE        Step 1 list AND the LOCO files named inside it.

Key options:
  --threads N        OpenMP workers; set according to available CPUs/memory.
  --bsize N          Smaller blocks can reduce memory requirements.
  --lowmem           Spill Step 1 predictions to disk; provide writable scratch.
  --gz               Write supported outputs compressed; .gz inputs auto-detected.
  --ignore-pred      Skip Step 1 adjustment only when scientifically intended.
  --t2e              Survival analysis; cannot combine with --interaction in 4.1.3.

Key outputs:
  Step 1: PREFIX.log, PREFIX_pred.list, phenotype .loco[.gz] predictions.
  Step 2: PREFIX.log and phenotype-specific .regenie[.gz] association tables.
  Keep the prediction list and its LOCO files together for reuse by Step 2.

Backend selection (prefix any command above with the same environment setting):
  TAFFISH_CONTAINER_BACKEND=docker taf-regenie -- --version
  TAFFISH_CONTAINER_BACKEND=podman taf-regenie -- --version
  TAFFISH_CONTAINER_BACKEND=apptainer taf-regenie -- --version
  Docker/Podman: native amd64 or arm64 Linux containers.
  Apptainer: Linux host with matching image architecture; not macOS.
  On macOS use Docker/Podman, or run the Apptainer command on a Linux server.

Paths and shared inputs:
  Run from a host directory containing the inputs, results, and scratch.
  TAFFISH mounts that working directory; write only to your output/scratch.
  To reuse a site-prepared cohort or prediction set outside it, bind explicitly:
  TAFFISH_DOCKER_RUN_ARGS='-v /site/study:/inputs:ro' \
    TAFFISH_CONTAINER_BACKEND=docker taf-regenie -- --bed /inputs/cohort --help
  TAFFISH_PODMAN_RUN_ARGS='-v /site/study:/inputs:ro' \
    TAFFISH_CONTAINER_BACKEND=podman taf-regenie -- --bed /inputs/cohort --help
  TAFFISH_APPTAINER_RUN_ARGS='--bind /site/study:/inputs:ro' \
    TAFFISH_CONTAINER_BACKEND=apptainer taf-regenie -- --bed /inputs/cohort --help
  Replace --help with your analysis options. Keep paths inside --pred valid
  in the container; readonly sharing does not rewrite prediction-list paths.

Immediate troubleshooting:
  Missing predictions: inspect paths in PREFIX_pred.list and check their mounts.
  Permission denied: choose your own writable --out/--lowmem-prefix parents.
  Existing prefixes may be overwritten; create a fresh result directory.
  Out of memory: reduce --bsize/--threads, use --lowmem and sufficient disk.
  Prefer paths without spaces; TAFFISH shell arguments containing spaces need
  preserved inner quotes, e.g. --phenoFile "'phenotype table.tsv'".

More help:
  taf-regenie regenie --helpFull
  https://rgcgithub.github.io/regenie/options/
  https://github.com/taffish/regenie

Wrapper options:
  taf-regenie --help       This usage help.
  taf-regenie --version    Wrapper identity (upstream reports v4.1.3.gz).
  taf-regenie --compile    Generated shell; does not run the analysis.

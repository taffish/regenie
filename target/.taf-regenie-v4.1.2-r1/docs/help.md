regenie 4.1.2-r1

Purpose:
  REGENIE v4.1.2 for scalable whole-genome regression and association
  testing. The build includes gzip, OpenBLAS, OpenMP, and HTSlib support.

Usage:
  taf-regenie -- --help
  taf-regenie -- --version
  taf-regenie -- --step 1 [INPUTS] [OPTIONS] --out PREFIX
  taf-regenie -- --step 2 [INPUTS] [OPTIONS] --out PREFIX

Typical Step 1:
  taf-regenie -- --step 1 --bed cohort \
    --phenoFile phenotypes.tsv --covarFile covariates.tsv \
    --bsize 1000 --lowmem --lowmem-prefix scratch/regenie \
    --out results/step1

Typical Step 2:
  taf-regenie -- --step 2 --bgen imputed.bgen \
    --sample imputed.sample --phenoFile phenotypes.tsv \
    --covarFile covariates.tsv --pred results/step1_pred.list \
    --bsize 400 --out results/step2

Binary-trait Step 2:
  taf-regenie -- --step 2 --bgen imputed.bgen \
    --sample imputed.sample --phenoFile binary.tsv \
    --covarFile covariates.tsv --pred results/step1_pred.list \
    --bt --firth --approx --pThresh 0.01 --bsize 400 \
    --out results/binary

Genotype inputs:
  --bed PREFIX      PLINK BED/BIM/FAM dataset.
  --pgen PREFIX     PLINK 2 PGEN/PVAR/PSAM dataset.
  --bgen FILE       BGEN dataset; add --sample/--bgi when needed.

Required analysis inputs:
  --phenoFile FILE  Phenotype table with matching FID/IID values.
  --covarFile FILE  Optional continuous/categorical covariates.
  --pred FILE       Step 1 prediction list normally used by Step 2.
  --out PREFIX      Output prefix; its parent directory must exist.

Common options:
  --threads N       OpenMP thread count.
  --bsize N         Genotype block size; affects memory and speed.
  --lowmem          Store Step 1 block predictions on disk.
  --lowmem-prefix P Writable scratch prefix for --lowmem.
  --bt/--ct/--t2e   Binary, count, or time-to-event trait modes.
  --gz              Read/write supported gzip-compressed tables.
  --ignore-pred     Run Step 2 without Step 1 predictions when intentional.

Additional analysis surfaces:
  Firth/SPA corrections, burden and SKAT/SKATO/ACAT tests,
  interactions, conditional analyses, multi-trait tests, HTP output,
  LD/correlation output, and REMETA LD matrices are supported.

Key outputs:
  Step 1            PREFIX_pred.list, phenotype .loco files, PREFIX.log.
  Step 2            phenotype-specific .regenie tables and PREFIX.log.
  Optional          masks, .corr, HTP, .rg.ld, and .rg.ld.idx.gz files.

Platform and resources:
  Native platforms are linux/amd64 and linux/arm64. No database, reference
  panel, or cohort is downloaded. Large runs need cohort-dependent memory
  and scratch space; --lowmem trades disk I/O for lower memory use.

Boundaries:
  PLINK/PLINK2, QCTOOL, BCFtools, bgenix, REMETA, R, and reference data are
  not bundled. Prepare and QC genotype data with suitable external tools.
  The included tiny upstream example is for learning and smoke tests only.
  REGENIE has no GUI or browser service; this is a command-line app.
  Tiny smoke tests do not replace production statistical validation.

Detailed documentation:
  https://rgcgithub.github.io/regenie/
  https://rgcgithub.github.io/regenie/options/

Wrapper options:
  taf-regenie --help       Show this TAFFISH help.
  taf-regenie --version    Show TAFFISH wrapper version.
  taf-regenie --compile    Print the generated wrapper code.
  taf-regenie -- --help    Pass option-leading arguments to regenie.

#!/bin/sh
set -eu

mode=${1:-}
if [ "$#" != 1 ]; then
  echo "usage: regenie-smoke MODE" >&2
  exit 2
fi
case "$mode" in
  buildtime|identity|interfaces|step1-gzip|step2-bgen|pgen|interaction|gene-remeta|correlation) ;;
  *) echo "unknown regenie-smoke mode: $mode" >&2; exit 2 ;;
esac

# Never remove a caller-supplied path; own one fresh, private scratch directory.
work=$(mktemp -d "${TMPDIR:-/tmp}/taf-regenie.XXXXXXXX")
stage=$mode
finish() {
  status=$?
  trap - EXIT HUP INT TERM
  if [ "$status" -ne 0 ]; then
    echo "regenie-smoke: mode=$mode stage=$stage failed (exit $status)" >&2
    for log in "$work"/*.txt "$work"/*.log; do
      [ -f "$log" ] || continue
      echo "--- ${log##*/} (last 60 lines) ---" >&2
      tail -n 60 "$log" >&2 || :
    done
  fi
  rm -rf -- "$work"
  exit "$status"
}
trap finish EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

root=/opt/regenie/share/regenie/example
source_info=/opt/regenie/share/doc/regenie/source.txt

assert_runtime() {
  stage=runtime-version
  regenie --version >"${work}/version.txt" 2>&1
  grep -E '(^|[[:space:]])v4\.1\.3\.1\.gz($|[[:space:]])' "${work}/version.txt" >/dev/null
  stage=runtime-linkage
  ldd "$(command -v regenie)" >"${work}/ldd.txt"
  if grep -F 'not found' "${work}/ldd.txt"; then exit 1; fi
}

case "${mode}" in
  buildtime)
    assert_runtime
    stage=buildtime-help
    regenie --help >"${work}/help.txt" 2>&1
    grep -F -- '--step INT' "${work}/help.txt" >/dev/null
    grep -F -- '--bgen FILE' "${work}/help.txt" >/dev/null
    grep -F -- '--pgen PREFIX' "${work}/help.txt" >/dev/null
    # REGENIE deliberately excludes the upstream "Extra" option group from
    # both --help and --helpFull. Pairing those flags with --help still makes
    # cxxopts validate that the hidden interfaces are registered.
    regenie --help --ct --mt --remeta-save-ld >"${work}/extra.txt" 2>&1
    ;;
  identity)
    assert_runtime
    stage=source-identity
    grep -Fx 'upstream_tag=v4.1.3.1' "${source_info}" >/dev/null
    grep -Fx 'upstream_commit=65ec67f7382bb8c869ced0e7f1ca0857e7484225' \
      "${source_info}" >/dev/null
    grep -Fx 'source_sha256=8dacc5b854f73544de0f53219397be92ae85cc5649dd80b1573df9357c3b8bf5' \
      "${source_info}" >/dev/null
    grep -Fx 'build_features=OpenBLAS,Boost_IOStreams,HTSlib,OpenMP' \
      "${source_info}" >/dev/null
    binary_sha=$(sha256sum "$(command -v regenie)" | awk '{print $1}')
    grep -Fx "runtime_binary_sha256=${binary_sha}" "${source_info}" >/dev/null
    grep -F 'libboost_iostreams' "${work}/ldd.txt" >/dev/null
    grep -F 'libopenblas' "${work}/ldd.txt" >/dev/null
    test -s /opt/regenie/share/licenses/regenie/REGENIE-LICENSE
    test -s /opt/regenie/share/licenses/regenie/BGEN-LICENSE
    test -s /opt/regenie/share/licenses/regenie/HTSlib-LICENSE
    test -s /opt/regenie/share/regenie/scripts/parseLD.r
    ;;
  interfaces)
    regenie --help >"${work}/help.txt" 2>&1
    for marker in \
      '--step INT' '--bed PREFIX' '--bgen FILE' '--pgen PREFIX' '--bt' \
      '--t2e' '--firth' '--spa' '--vc-tests STRING' '--interaction STRING' \
      '--condition-list FILE' '--htp STRING'; do
      grep -F -- "${marker}" "${work}/help.txt" >/dev/null
    done
    regenie --helpFull >"${work}/help-full.txt" 2>&1
    grep -F -- '--compute-corr' "${work}/help-full.txt" >/dev/null
    regenie --help --ct --mt --remeta-save-ld >"${work}/extra.txt" 2>&1
    ;;
  step1-gzip)
    regenie \
      --step 1 \
      --bed "${root}/example" \
      --exclude "${root}/snplist_rm.txt" \
      --covarFile "${root}/covariates.txt.gz" \
      --phenoFile "${root}/phenotype_bin.txt.gz" \
      --remove "${root}/fid_iid_to_remove.txt" \
      --bsize 100 \
      --threads 1 \
      --bt --lowmem --gz \
      --lowmem-prefix "${work}/tmp_rg" \
      --out "${work}/fit_bin" \
      >"${work}/stdout.txt" 2>"${work}/stderr.txt"
    test -s "${work}/fit_bin.log"
    test -s "${work}/fit_bin_pred.list"
    test -s "${work}/fit_bin_1.loco.gz"
    test -s "${work}/fit_bin_2.loco.gz"
    gzip -t "${work}/fit_bin_1.loco.gz"
    # Check real prediction structure, not architecture-sensitive printed rounding.
    gzip -cd "${work}/fit_bin_1.loco.gz" >"${work}/prediction.txt"
    awk 'NR==1 {n=NF} NR>1 {if(NF!=n) exit 1; rows++} END {if(n<3 || rows<1) exit 1}' "${work}/prediction.txt"
    ;;
  step2-bgen)
    stage=step2-bgen-step1
    regenie \
      --step 1 \
      --bed "${root}/example" \
      --exclude "${root}/snplist_rm.txt" \
      --covarFile "${root}/covariates.txt" \
      --phenoFile "${root}/phenotype_bin.txt" \
      --remove "${root}/fid_iid_to_remove.txt" \
      --bsize 100 \
      --threads 1 \
      --bt --lowmem \
      --lowmem-prefix "${work}/tmp_rg" \
      --out "${work}/fit_bin" \
      >"${work}/step1.stdout.txt" 2>"${work}/step1.stderr.txt"
    stage=step2-bgen-step2
    regenie \
      --step 2 \
      --bgen "${root}/example.bgen" \
      --covarFile "${root}/covariates.txt" \
      --phenoFile "${root}/phenotype_bin.txt" \
      --remove "${root}/fid_iid_to_remove.txt" \
      --bsize 200 \
      --threads 1 \
      --bt --firth --approx --pThresh 0.01 \
      --pred "${work}/fit_bin_pred.list" \
      --out "${work}/test_bin_firth" \
      >"${work}/step2.stdout.txt" 2>"${work}/step2.stderr.txt"
    test -s "${work}/test_bin_firth_Y1.regenie"
    test "$(wc -l < "${work}/test_bin_firth_Y1.regenie" | tr -d ' ')" = 1001
    grep -F 'ADD' "${work}/test_bin_firth_Y1.regenie" >/dev/null
    ;;
  pgen)
    regenie \
      --step 2 \
      --pgen "${root}/example" \
      --covarFile "${root}/covariates.txt" \
      --phenoFile "${root}/phenotype.txt" \
      --phenoCol Y1 \
      --bsize 200 \
      --threads 1 \
      --ignore-pred \
      --out "${work}/pgen" \
      >"${work}/stdout.txt" 2>"${work}/stderr.txt"
    test -s "${work}/pgen_Y1.regenie"
    test "$(wc -l < "${work}/pgen_Y1.regenie" | tr -d ' ')" = 1001
    grep -F 'ADD' "${work}/pgen_Y1.regenie" >/dev/null
    ;;
  interaction)
    regenie \
      --step 2 \
      --bed "${root}/example" \
      --covarFile "${root}/covariates_wBin.txt" \
      --phenoFile "${root}/phenotype_bin.txt" \
      --bsize 200 \
      --threads 1 \
      --ignore-pred \
      --covarColList V1,V5 \
      --catCovarList V5 \
      --interaction V5 \
      --force-qt \
      --out "${work}/interaction" \
      >"${work}/stdout.txt" 2>"${work}/stderr.txt"
    test -s "${work}/interaction_Y1.regenie"
    test "$(grep -c '^1 1 .*ADD-INT' "${work}/interaction_Y1.regenie")" = 5
    ;;
  gene-remeta)
    regenie \
      --step 2 \
      --bed "${root}/example_3chr" \
      --covarFile "${root}/covariates.txt" \
      --phenoFile "${root}/phenotype_bin.txt" \
      --phenoCol Y1 \
      --set-list "${root}/example_3chr.setlist" \
      --anno-file "${root}/example_3chr.annotations" \
      --mask-def "${root}/example_3chr.masks" \
      --vc-tests skat \
      --vc-MACthr 0 \
      --bsize 15 \
      --threads 1 \
      --aaf-bins 0.2 \
      --write-mask-snplist \
      --remeta-save-ld \
      --htp TEST \
      --ignore-pred \
      --force-qt \
      --out "${work}/gene" \
      >"${work}/stdout.txt" 2>"${work}/stderr.txt"
    test -s "${work}/gene_Y1.regenie"
    grep -E 'all.*SKAT' "${work}/gene_Y1.regenie" >/dev/null
    test -s "${work}/gene_Y1.rg.ld"
    test -s "${work}/gene_Y1.rg.ld.idx.gz"
    gzip -t "${work}/gene_Y1.rg.ld.idx.gz"
    ;;
  correlation)
    awk 'NR <= 10 {print $2}' "${root}/example.bim" >"${work}/variants.txt"
    regenie \
      --step 2 \
      --bed "${root}/example" \
      --phenoFile "${root}/phenotype.txt" \
      --phenoCol Y1 \
      --extract "${work}/variants.txt" \
      --compute-corr \
      --output-corr-text \
      --bsize 10 \
      --ignore-pred \
      --threads 1 \
      --out "${work}/corr" \
      >"${work}/stdout.txt" 2>"${work}/stderr.txt"
    test -s "${work}/corr.corr"
    test -s "${work}/corr.corr.snplist"
    test "$(wc -l < "${work}/corr.corr.snplist" | tr -d ' ')" = 10
    ;;
  *)
    echo "unknown regenie-smoke mode: ${mode}" >&2
    exit 2
    ;;
esac
printf '%s\n' "regenie-smoke: mode=$mode PASS"

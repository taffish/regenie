#!/bin/sh
set -eu

mode=${1:-}
work=${2:-}

if [ -z "${mode}" ] || [ -z "${work}" ]; then
  echo "usage: regenie-smoke MODE WORKDIR" >&2
  exit 2
fi

root=/opt/regenie/share/regenie/example
source_info=/opt/regenie/share/doc/regenie/source.txt

prepare_work() {
  rm -rf "${work}"
  mkdir -p "${work}"
}

assert_runtime() {
  regenie --version 2>&1 | grep -F 'v4.1.2.gz' >/dev/null
  ldd "$(command -v regenie)" >"${work}/ldd.txt"
  if grep -F 'not found' "${work}/ldd.txt"; then exit 1; fi
}

case "${mode}" in
  buildtime)
    prepare_work
    assert_runtime
    regenie --help >"${work}/help.txt" 2>&1
    grep -F -- '--step INT' "${work}/help.txt" >/dev/null
    grep -F -- '--bgen FILE' "${work}/help.txt" >/dev/null
    grep -F -- '--pgen PREFIX' "${work}/help.txt" >/dev/null
    # REGENIE deliberately excludes the upstream "Extra" option group from
    # both --help and --helpFull. Pairing those flags with --help still makes
    # cxxopts validate that the hidden interfaces are registered.
    regenie --help --ct --mt --remeta-save-ld >"${work}/extra.txt" 2>&1
    rm -rf "${work}"
    ;;
  identity)
    prepare_work
    assert_runtime
    grep -Fx 'upstream_tag=v4.1.2' "${source_info}" >/dev/null
    grep -Fx 'upstream_commit=5f924b9bf54c1c7597174345def6eb2f1dee712c' \
      "${source_info}" >/dev/null
    grep -Fx 'source_sha256=9b78c2fe9b16f231d7f8402acd2b9c617f0264215b63a0b7056eeff6fdcd2a9f' \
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
    rm -rf "${work}"
    ;;
  interfaces)
    prepare_work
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
    rm -rf "${work}"
    ;;
  step1-gzip)
    prepare_work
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
    grep -F '0.4504' "${work}/fit_bin.log" | grep -F 'min value' >/dev/null
    rm -rf "${work}"
    ;;
  step2-bgen)
    prepare_work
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
    rm -rf "${work}"
    ;;
  pgen)
    prepare_work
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
    rm -rf "${work}"
    ;;
  interaction)
    prepare_work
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
    rm -rf "${work}"
    ;;
  gene-remeta)
    prepare_work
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
    rm -rf "${work}"
    ;;
  correlation)
    prepare_work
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
    rm -rf "${work}"
    ;;
  *)
    echo "unknown regenie-smoke mode: ${mode}" >&2
    exit 2
    ;;
esac

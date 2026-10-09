#!/bin/sh
# 独立维护者负向回归：在容器内执行；不修改原始程序或生产数据。
set -eu
probe=$(mktemp -d "${TMPDIR:-/tmp}/regenie-diagnostics.XXXXXXXX")
trap 'rm -rf -- "$probe"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
mkdir "$probe/bin" "$probe/scratch"
REGENIE_REAL=$(command -v regenie)
export REGENIE_REAL
cat > "$probe/bin/regenie" <<'SH'
#!/bin/sh
case "$FAIL_AT:$*" in
  version:--version|help:--help|step1:*'--step 1 '*|step2:*'--step 2 '*|pgen:*'--pgen '*)
    echo "INJECTED_REGENIE_FAILURE_42:$FAIL_AT" >&2
    exit 42 ;;
esac
exec "$REGENIE_REAL" "$@"
SH
# ldd仍检查真实二进制；避免故障代理脚本让help阶段提前失败于linkage。
cat > "$probe/bin/ldd" <<'SH'
#!/bin/sh
exec /usr/bin/ldd "$REGENIE_REAL"
SH
chmod 755 "$probe/bin/regenie" "$probe/bin/ldd"
for phase in version help step1 step2 pgen; do
  case "$phase" in
    version) mode=buildtime; stage=runtime-version ;;
    help) mode=buildtime; stage=buildtime-help ;;
    step1) mode=step2-bgen; stage=step2-bgen-step1 ;;
    step2) mode=step2-bgen; stage=step2-bgen-step2 ;;
    pgen) mode=pgen; stage=pgen ;;
  esac
  if FAIL_AT="$phase" TMPDIR="$probe/scratch" PATH="$probe/bin:$PATH" \
       regenie-smoke "$mode" > "$probe/$phase.log" 2>&1; then
    cat "$probe/$phase.log"; echo "unexpected success: $phase" >&2; exit 1
  else
    code=$?
  fi
  cat "$probe/$phase.log"
  test "$code" = 42
  grep -F "mode=$mode stage=$stage failed (exit 42)" "$probe/$phase.log"
  grep -F "INJECTED_REGENIE_FAILURE_42:$phase" "$probe/$phase.log"
  if grep -F ' PASS' "$probe/$phase.log"; then exit 1; fi
  test -z "$(find "$probe/scratch" -mindepth 1 -print)"
  printf 'smoke-diagnostics: %s PASS\n' "$phase"
done

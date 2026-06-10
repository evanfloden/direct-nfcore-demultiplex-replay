#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

CANARY_DIR="$(mktemp -d "${TMPDIR:-/tmp}/direct-nfcore-demux-canary.XXXXXX")"
trap 'rm -rf "${CANARY_DIR}"' EXIT

mkdir -p "${CANARY_DIR}/flowcell/InterOp" "${CANARY_DIR}/flowcell/Config"
printf '<RunInfo></RunInfo>\n' > "${CANARY_DIR}/flowcell/RunInfo.xml"
printf 'stub\n' > "${CANARY_DIR}/flowcell/InterOp/QMetricsOut.bin"
printf 'stub\n' > "${CANARY_DIR}/flowcell/Config/RunParameters.xml"
printf '[Header]\n\n[Reads]\n110\n\n[Settings]\n\n[Data]\nSample_ID,Sample_Name,Description,Sample_Project\nSample1,Sample1,,\n' > "${CANARY_DIR}/SampleSheet.csv"
(cd "${CANARY_DIR}/flowcell" && tar -czf "${CANARY_DIR}/flowcell.tar.gz" RunInfo.xml InterOp Config)

cat > "${CANARY_DIR}/local-no-tower.config" <<'EOF'
tower {
  enabled = false
}
EOF

mkdir -p "${CANARY_DIR}/bin"
cat > "${CANARY_DIR}/bin/python" <<'EOF'
#!/usr/bin/env bash
if [[ "$*" == *"multiqc_sav"* || "$*" == *"interop"* ]]; then
  printf '0.0.0-local-stub\n'
  exit 0
fi
exec python3 "$@"
EOF
cat > "${CANARY_DIR}/bin/multiqc" <<'EOF'
#!/usr/bin/env bash
printf 'multiqc, version 0.0.0-local-stub\n'
EOF
chmod +x "${CANARY_DIR}/bin/python" "${CANARY_DIR}/bin/multiqc"

env -u TOWER_ACCESS_TOKEN -u TOWER_WORKSPACE_ID -u TOWER_WORKFLOW_ID \
  PATH="${CANARY_DIR}/bin:${PATH}" \
  nextflow -C nextflow.config,"${CANARY_DIR}/local-no-tower.config" run . \
    -profile local_stub \
    -stub-run \
    -ansi-log false \
    -work-dir work_stub \
    --flowcell_tar "${CANARY_DIR}/flowcell.tar.gz" \
    --samplesheet "${CANARY_DIR}/SampleSheet.csv" \
    --outdir "${SCRIPT_DIR}/stub_results"

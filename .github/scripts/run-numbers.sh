#!/usr/bin/env bash
set -euo pipefail

job=$(zowe zos-jobs submit local-file NUMBERS.JCL --wait-for-output --rfj)
job_id=$(jq -er '.data.jobid' <<< "$job")
rc=$(jq -r '.data.retcode // "unknown"' <<< "$job")
printf 'NUMBERSJ %s (%s)\n' "$job_id" "$rc"

spool=$(zowe zos-jobs list spool-files-by-jobid "$job_id" --rfj)
report_id=$(jq -r '.data[] | select(.stepname == "RUN" and .ddname == "SYSOUT") | .id' <<< "$spool")
if [[ $rc != 'CC '* || -z $report_id ]]; then
  echo '::error::NUMBERS did not complete with a RUN:SYSOUT report'
  jq -r '
    .data[] | select(.ddname == "JESYSMSG" or .stepname == "GEN" or .stepname == "COPY2DS")
    | [.ddname, .id] | @tsv
  ' <<< "$spool" | while IFS=$'\t' read -r dd id; do
    printf '\n--- %s ---\n' "$dd"
    zowe zos-jobs view spool-file-by-id "$job_id" "$id" || true
  done
  exit 1
fi

report=$(zowe zos-jobs view spool-file-by-id "$job_id" "$report_id")
printf '%s\n' "$report"
# NUMBERS intentionally exercises both passing and failing assertions.
awk '
  /^[[:space:]]*[0-9]+ TEST CASES WERE EXECUTED/ { total = $1 }
  /^[[:space:]]*PASS:/ { passed++; if (index($0, "(should fail)")) unexpected++ }
  /^[[:space:]]*[*]+[[:space:]]+FAIL:/ {
    failed++; if (!index($0, "(should fail)")) unexpected++
  }
  END { exit !(total == 60 && passed == 35 && failed == 25 && !unexpected) }
' <<< "$report" || { echo '::error::Unexpected NUMBERS test results'; exit 1; }

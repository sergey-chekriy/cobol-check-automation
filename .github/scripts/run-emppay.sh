#!/usr/bin/env bash
set -euo pipefail

job=$(zowe zos-jobs submit local-file EMPPAY.JCL --wait-for-output --rfj)
job_id=$(jq -er '.data.jobid' <<< "$job")
rc=$(jq -r '.data.retcode // "unknown"' <<< "$job")
printf 'EMPPAYJ %s (%s)\n' "$job_id" "$rc"

spool=$(zowe zos-jobs list spool-files-by-jobid "$job_id" --rfj)
report_id=$(jq -r '.data[] | select(.stepname == "RUN" and .ddname == "SYSOUT") | .id' <<< "$spool")
if [[ $rc != 'CC '* || -z $report_id ]]; then
  echo '::error::EMPPAY did not complete with a RUN:SYSOUT report'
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
# EMPPAY intentionally exercises both passing and failing assertions.
awk '
  /^[[:space:]]*[0-9]+ TEST CASES WERE EXECUTED/ { total = $1 }
  /^[[:space:]]*PASS:/ { passed++ }
  /^[[:space:]]*[*]+[[:space:]]+FAIL:/ { failed++ }
  END { exit !(total == 4 && passed == 4 && !failed) }
' <<< "$report" || { echo '::error::Unexpected EMPPAY test results'; exit 1; }
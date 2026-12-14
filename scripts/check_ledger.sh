#!/bin/bash

failures=0

check_structure() {
  local dir
  for dir in batches scripts tests/sample_batches; do
    if [[ ! -d "$dir" ]]; then
      echo "[FAIL] missing directory: $dir"
      (( failures++ ))
    fi
  done
  if [[ ! -f tests/expected_output.txt ]]; then
    echo "[FAIL] missing file: tests/expected_output.txt"
    (( failures++ ))
  fi
}

check_scripts() {
  local script line1
  for script in scripts/*.sh; do
    line1=$(head -n1 "$script")
    if [[ "$line1" != "#!/usr/bin/env bash" && "$line1" != "#!/bin/bash" ]]; then
      echo "[FAIL] bad shebang in $script: $line1"
      (( failures++ ))
    fi
    if [[ ! -x "$script" ]]; then
      echo "[FAIL] not executable: $script"
      (( failures++ ))
    fi
    if ! bash -n "$script"; then
      echo "[FAIL] syntax error: $script"
      (( failures++ ))
    fi
  done
}

check_secrets() {
  if grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/; then
    echo "[FAIL] potential secret found"
    (( failures++ ))
  fi
}

check_batches() {
  local csv tx_id category status amount extra
  for csv in batches/*.csv; do
    if [[ ! -s "$csv" ]]; then
      echo "[FAIL] empty file: $csv"
      (( failures++ ))
    fi
    while IFS=, read -r tx_id category status amount extra; do
      if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
        echo "[FAIL] bad columns in $csv: $tx_id,$category,$status,$amount,$extra"
        (( failures++ ))
      fi
      if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
        echo "[FAIL] invalid status '$status' in $csv"
        (( failures++ ))
      fi
      if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
        echo "[FAIL] invalid amount '$amount' in $csv"
        (( failures++ ))
      fi
    done < "$csv"
  done
}

check_functional_test() {
  if ! diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    echo "[FAIL] report does not match tests/expected_output.txt"
    (( failures++ ))
  fi
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if (( failures == 0 )); then
  echo "RESULT: ALL CHECKS PASSED!"
  exit 0
fi
echo "RESULT: $failures CHECK(S) FAILED!" >&2
exit 1

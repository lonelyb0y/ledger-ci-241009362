#!/bin/bash

target_dir="${1:-batches}"
maintainer_id="241009362"
csv_files=("$target_dir"/*.csv)
high_value_limit=600
high_value_tx=0
total_tx=0
total_issues=0
approved_volume=0
declare -A cat_tx cat_approved cat_issues

if [[ ! -d "$target_dir" ]]; then
  echo "Error: not a directory" >&2
  exit 1
fi

if [[ ! -f "${csv_files[0]}" ]]; then
  echo "Error: no .csv files found in '$target_dir'" >&2
  exit 1
fi

for filepath in "${csv_files[@]}"; do
  while IFS=, read -r tx_id category status amount; do
    (( total_tx++ ))
    (( cat_tx["$category"]++))
    if [[ "$status" == "APPROVED" ]]; then
      (( approved_volume += amount ))
      (( cat_approved["$category"] += amount ))
    elif [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
      (( total_issues++))
      (( cat_issues["$category"]++))
    fi

    if (( amount > high_value_limit)); then
      (( high_value_tx++))
    fi
  done < "$filepath"
done         

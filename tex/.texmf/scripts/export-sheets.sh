#!/bin/bash
#
# Exports the ODS sheets from LibreOffice to CSV files, and formats them to be compatible with 'csvsimple'.
#
# $@: export the sheets from these directories. The CSV files will be created in the same directory.

set -e

current_dir=$(dirname `realpath "${BASH_SOURCE[0]}"`)

# Exports the sheets to CSV
ods_files=()
for dir in "$@"; do
	for f in "${dir%/}"/*.ods; do
		[ -e "$f" ] && ods_files+=("$f")
	done
done
if [ "${#ods_files[@]}" -gt 0 ]; then
	"$current_dir/export_ods_to_csv.py" "${ods_files[@]}"
fi

# Formats the CSV files to be compatible with 'csvsimple'
csv_files=()
for dir in "$@"; do
	for f in "${dir%/}"/*.csv; do
		[ -e "$f" ] && csv_files+=("$f")
	done
done
if [ "${#csv_files[@]}" -gt 0 ]; then
	"$current_dir/format_csv_to_csvsimple.py" "${csv_files[@]}"
fi

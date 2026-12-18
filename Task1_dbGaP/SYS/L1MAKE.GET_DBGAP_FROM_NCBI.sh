#!/bin/bash

##########################################
# program name  : L1MAKE.GET_DBGAP_FROM_NCBI.sh
#
# usage         : L1MAKE.GET_DBGAP_FROM_NCBI.sh
#
# description   : Downloads and extracts the dbgap archive from NCBI directory.
#
#		  Source: https://ftp.ncbi.nlm.nih.gov/dbgap/NLM_Challenge/dbgap.tar.gz
#
# creation date : 2026/11/11
# author        : LasigeBioTM
#
##########################################

set -euo pipefail

#### INITIAL SETUP
#
# Loads DIRECTORIES FILE
SCRIPT_LOC=$(readlink -f $0 | rev | cut -d'/' -f2- | rev)

DIRECTORIES_FILE="$SCRIPT_LOC/DIRECTORIES" # full path to DIRECTORIES FILE

[ ! -s "$DIRECTORIES_FILE" ] && exit 1

source "$DIRECTORIES_FILE"

SOURCE_URL="https://ftp.ncbi.nlm.nih.gov/dbgap/NLM_Challenge/dbgap.tar.gz"
OUTPUT_FILE="$lv1d/dbgap.tar.gz"

#
####

#### DATA EXTRACTION 
#

# == Downloads the dbgap archive
echo "================================================"
echo "       NCBI DBGAP ARCHIVE DOWNLOADER"
echo "================================================"
echo "Source: $SOURCE_URL"
echo "Output: $OUTPUT_FILE"
echo

echo "[1/3] Downloading dbGaP dataset..."
wget -c "$SOURCE_URL" -O "$OUTPUT_FILE"

# == Verify archive integrity
echo "[2/3] Checking archive..."
gzip -t "$OUTPUT_FILE"

# == Extract
echo "[3/3] Extracting archive..."
tar -xzf "$OUTPUT_FILE" -C $lv1d/

#
####

#### END PROCESSING
#
rm -f $OUTPUT_FILE

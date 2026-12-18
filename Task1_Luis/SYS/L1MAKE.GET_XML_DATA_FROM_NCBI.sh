#!/bin/bash

##########################################
# program name  : L1MAKE.GET_XML_DATA_FROM_NCBI.sh
#
# usage         : L1MAKE.GET_XML_DATA_FROM_NCBI.sh <num_archives>
#
# description   : Downloads and extracts XML files from the NCBI PubMed
#                 SPARK FTP directory.
#		  If <num_archives> is specified, then it extracts the first
# 		  <num_archives> XML files. Otherwise, it extracts all XML files
#		  from the NCBI PubMed SPARK FTP directory.
#
#		  Source: https://ftp.ncbi.nlm.nih.gov/pubmed/.pubmed-spark/
#
# creation date : 2026/11/11
# author        : LasigeBioTM
#
##########################################

#### INITIAL SETUP
#
# Loads DIRECTORIES FILE
SCRIPT_LOC=$(readlink -f $0 | rev | cut -d'/' -f2- | rev)

DIRECTORIES_FILE="$SCRIPT_LOC/DIRECTORIES" # full path to DIRECTORIES FILE

[ ! -s "$DIRECTORIES_FILE" ] && exit 1

source "$DIRECTORIES_FILE"

SOURCE_URL="https://ftp.ncbi.nlm.nih.gov/pubmed/.pubmed-spark/"
OUTPUT_DIR="$lv1d/PUBMED_SPARK"

# number of XML archives given as input
narchives=$1
#
####

#### DATA EXTRACTION 
#

# == Create output directory
if ! [ -d "$OUTPUT_DIR" ]; then
	mkdir -p "$OUTPUT_DIR"
fi

echo "================================================"
echo "       NCBI PUBMED SPARK DOWNLOADER"
echo "================================================"
echo "Source: $SOURCE_URL"
echo "Output: $OUTPUT_DIR"
echo

cd "$OUTPUT_DIR"

# == Downloads the XML archives
echo "[1/4] Retrieving NCBI directory listing..."

wget -q -O index.html "$SOURCE_URL"

if ! [ -s $narchives ]; then
	echo "[2/4] Identifying first $narchives XML archives..."

	mapfile -t ARCHIVES < <(
	    grep -oE 'href="[^"]+\.xml\.gz"' index.html |
	    cut -d '"' -f 2 |
	    sort -V |
	    head -n $narchives
	)

	if (( ${#ARCHIVES[@]} != $narchives )); then
	    echo "ERROR: Expected $narchives archives, found ${#ARCHIVES[@]}."
	    exit 1
	fi
else
	echo "[2/4] Selecting all XML archives..."
	
	mapfile -t ARCHIVES < <(
	    grep -oE 'href="[^"]+\.xml\.gz"' index.html |
	    cut -d '"' -f 2 |
	    sort -V
	)

	if (( ${#ARCHIVES[@]} <= 0 )); then
	    echo "ERROR: Expected to find all archives, found ${#ARCHIVES[@]}."
	    exit 1
	fi
fi

echo "Archives selected:"
printf '  %s\n' "${ARCHIVES[@]}"

echo
echo "[3/4] Downloading archives..."

for file in "${ARCHIVES[@]}"; do
    echo "Downloading: $file"

    wget --continue "${SOURCE_URL}${file}" || {
        echo "ERROR: Failed to download $file"
        exit 1
    }
done


# == Extract XML files using gzip
echo "[4/4] Extracting XML files..."

for file in "${ARCHIVES[@]}"; do
    echo "Extracting: $file"
    gzip -dk "$file"
done

#
####

#### END PROCESSING
#
rm -f $OUTPUT_DIR/*.gz
rm -f $OUTPUT_DIR/index.html

#!/bin/bash

##########################################
# program name  : L2MAKE.PARSE_PHENO_DATASETS.sh
#
# usage         : L2MAKE.PARSE_PHENO_DATASETS.sh
#
# description   : Parses the xml files from the pheno datasets retrieved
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
#
####

#### DATA PROCESSING 
#
# processes the *data_dict.xml files from all studies in the dataset
# exceptions: datasets phs000006.v1.p1, phs000122.v1.p1, phs000215.v2.p1 because they are NULL
dir_pheno="$lv1d/dbgap/studies/*/pheno_datasets"

# == DATA_DICT FILES
echo "Processing xml data_dict files..."

for xml_file in $(find ${dir_pheno}/ \
	-type f -name "*data_dict.xml" \
	! -path "*/phs000006.v1.p1/*" \
	! -path "*/phs000122.v1.p1/*" \
	! -path "*/phs000215.v2.p1/*"); do
	file_name=$(basename ${xml_file} .xml)
	python UTILS.XML_TO_TXT_DATA_DICT.py -in=${xml_file} -out=$tmp-${file_name}
done

# joins all processed xml files in a single file
cat $tmp-* 		> $lv2d/PHENO_DATASETS/ALL_DATA_DICTS


# == VAR_SUMMARY FILES
echo "Processing xml var_summary files..."

for xml_file in $(find ${dir_pheno}/ \
	-type f -name "*var_summary.xml" \
	! -path "*/phs000006.v1.p1/*" \
	! -path "*/phs000122.v1.p1/*" \
	! -path "*/phs000215.v2.p1/*"); do
	file_name=$(basename ${xml_file} .xml)
	python UTILS.XML_TO_TXT_VAR_SUMMARY.py -in=${xml_file} -out=$tmp-${file_name}
done

# joins all processed xml files in a single file
cat $tmp-* 		> $lv2d/PHENO_DATASETS/ALL_VAR_SUMMARY
#
####

#### END PROCESSING
#
rm -rf $tmp-*

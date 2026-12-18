#!/bin/bash

##########################################
# program name  : L3MAKE.MAKE_PMC_FULL_TEXT_ARTICLES_DATASET.sh
#
# usage         : L3MAKE.MAKE_PMC_FULL_TEXT_ARTICLES_DATASET.sh
#
# description   : Makes the dataset file PMC_ARTICLES_FULL_TEXT.jsonl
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

# == GENERATES THE JSONL FILE
awk '
function json_str(s) {
    if (s == "_" || s == "" || s == "NULL") return "null"
    gsub(/_/, " ", s)
    gsub(/\\/, "\\\\", s)
    gsub(/"/, "\\\"", s)
    gsub(/\t/, "\\t", s)
    gsub(/\r/, "", s)
    return "\"" s "\""
}

function json_raw_id(s) {
    if (s == "_" || s == "" || s == "NULL") return "null"
    gsub(/\\/, "\\\\", s)
    gsub(/"/, "\\\"", s)
    return "\"" s "\""
}

function json_sections(s) {
    if (s == "_" || s == "" || s == "NULL") return "null"
    gsub(/\xe2\x96\x81/, " ", s)   # Restores the original blank spaces inside JSON sections
    return s
}

{
    printf "{\"pmcid\":%s,\"pmid\":%s,\"doi\":%s,\"title\":%s,\"abstract\":%s,\"sections\":%s,\"publication_date\":%s,\"journal\":%s}\n",
        json_raw_id($1),
        json_raw_id($2),
        json_raw_id($3),
        json_str($4),
        json_str($5),
        json_sections($6),
        json_raw_id($7),
        json_str($8)
}' $lv2d/PMC_ARTICLES_FULL_TEXT.txt > $lv3d/PMC_ARTICLES_FULL_TEXT.jsonl
# 1:PMCID 2:PMID 3:DOI 4:TITLE 5:ABSTRACT 6:SECTIONS 7:PUBLICATION_DATE 8:JOURNAL

#
####

#### END PROCESSING
#
rm -rf $tmp-*

#!/bin/bash
#
# program name  : ORCH.RUN_TASK1_DATASET_GENERATION.sh
#
# usage         : ORCH.RUN_TASK1_DATASET_GENERATION.sh
#
# description   : Orchestrator script to run the Dataset Generation step for Task1
#
# creation date : 2026/12/18
# author        : LasigeBioTM
#
#########################################

#### INITIAL SETUP
#
# Loads DIRECTORIES FILE
SCRIPT_LOC=$(readlink -f $0 | rev | cut -d'/' -f2- | rev)

DIRECTORIES_FILE="$SCRIPT_LOC/DIRECTORIES" # full path to DIRECTORIES FILE

[ ! -s "$DIRECTORIES_FILE" ] && exit 1

source "$DIRECTORIES_FILE"

#
####

#### SYSTEM PROCESSING 
#
echo "== DATASET GENERATION FOR TASK 1 =="
echo "  > L1MAKE.GET_XML_DATA_FROM_NCBI.sh"
$sysd/L1MAKE.GET_XML_DATA_FROM_NCBI.sh

echo "  > L1MAKE.GET_ARTICLES_FROM_PUBMED.sh"
$sysd/L1MAKE.GET_ARTICLES_FROM_PUBMED.sh

echo "  > L2MAKE.CONVERT_XML_FILES.sh"
$sysd/L2MAKE.CONVERT_XML_FILES.sh

echo "  > L3MAKE.MAKE_PUBMED_BASELINE_DATASET.sh"
$sysd/L3MAKE.MAKE_PUBMED_BASELINE_DATASET.sh

echo "  > L3MAKE.MAKE_PMC_FULL_TEXT_ARTICLES_DATASET.sh"
$sysd/L3MAKE.MAKE_PMC_FULL_TEXT_ARTICLES_DATASET.sh

echo "Execution complete!"
#
####

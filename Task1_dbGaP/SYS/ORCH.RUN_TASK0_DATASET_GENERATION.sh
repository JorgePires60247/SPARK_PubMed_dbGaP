#!/bin/bash
#
# program name  : ORCH.RUN_TASK0_DATASET_GENERATION.sh
#
# usage         : ORCH.RUN_TASK0_DATASET_GENERATION.sh
#
# description   : Orchestrator script to run the Dataset Generation step for Task0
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
echo "== DATASET GENERATION FOR TASK 0 =="
echo "  > L1MAKE.GET_DBGAP_FROM_NCBI.sh"
$sysd/L1MAKE.GET_DBGAP_FROM_NCBI.sh

echo "  > L2MAKE.PARSE_PHENO_DATASETS.sh"
$sysd/L2MAKE.PARSE_PHENO_DATASETS.sh

echo "  > L2MAKE.PARSE_JSON_VARIABLES.sh"
$sysd/L2MAKE.PARSE_JSON_VARIABLES.sh

echo "  > L3MAKE.GENERATE_ENUMERATED_TYPE_DATASET.sh"
$sysd/L3MAKE.GENERATE_ENUMERATED_TYPE_DATASET.sh

echo "  > L3MAKE.GENERATE_FULL_DATASET_1OP.sh"
$sysd/L3MAKE.GENERATE_FULL_DATASET_1OP.sh

echo "  > L3MAKE.GENERATE_FULL_DATASET_2OP.sh"
$sysd/L3MAKE.GENERATE_FULL_DATASET_2OP.sh

echo "  > L3MAKE.GENERATE_FULL_DATASET_3OP.sh"
$sysd/L3MAKE.GENERATE_FULL_DATASET_3OP.sh

echo "Execution complete!"
#
####

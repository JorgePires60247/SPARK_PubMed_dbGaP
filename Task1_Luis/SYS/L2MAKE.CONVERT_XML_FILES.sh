#!/bin/bash

##########################################
# program name  : L2MAKE.CONVERT_XML_FILES.sh
#
# usage         : L2MAKE.CONVERT_XML_FILES.sh
#
# description   : Calls the Python script that converts the XML files to TXT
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

SOURCE_DIR="$lv1d/PUBMED_SPARK"
#
####

#### DATA PROCESSING 
#
python UTILS.XML_TO_TXT.py -in $SOURCE_DIR/ -out $lv2d/
#
####

#!/bin/bash

##########################################
# program name  : L1MAKE.GET_ARTICLES_FROM_PUBMED.sh
#
# usage         : L1MAKE.GET_ARTICLES_FROM_PUBMED.sh
#
# description   : Calls on a Python script that uses entrez to extract the list of articles from Pubmed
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

INPUT_FILE="$lv1d/Challenge_PMCIDs.txt"
OUTPUT_FILE="$lv2d/PMC_ARTICLES_FULL_TEXT.txt"
EMAIL="fcXXXXX@alunos.fc.ul.pt"
#
####

#### DATA PROCESSING 
#
# 
python UTILS.GET_ARTICLES_FROM_PUBMED.py -in $INPUT_FILE -out $OUTPUT_FILE -email $EMAIL
#
####

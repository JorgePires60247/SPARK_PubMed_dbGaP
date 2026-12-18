#!/bin/bash

##########################################
# program name  : L3MAKE.GENERATE_FULL_DATASET_3OP.sh
#
# usage         : L3MAKE.GENERATE_FULL_DATASET_3OP.sh
#
# description   : Joins all information from all data_dicts and all json_variables in a 
#		   single uniform dataset in json format. 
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

# == standardizes the ALL_DATA_DICTS file so that it has all relevant information in 5 field records
cat $lv2d/PHENO_DATASETS/ALL_DATA_DICTS			|
# deletes all lines that do not start with "variable_id=".
# this is required because some lines start with blank spaces and have content that is not relevant.
sed '/^variable_id=/!d' 					|

# standardizes fields and keeps only the ones that have values stored as "value[code:XXX]"
awk '
BEGIN {
    # Separator for type_detail
    SEP = ";_"
}

# Resets all keys fields when a new variable_id is found
function reset_vars(new_id) {
    id = new_id
    name = "_"
    desc = "_"
    type = "_"
    type_detail = "_"
}

# Joins a new attribute to type_detail field
function add_detail(detalhe) {
    # 1. Ignores if empty or "_"
    if (detalhe == "" || detalhe == "_") {
        return
    }

    # 2. Ignores tags without value (ex: "unit=" ou "comment=")
    if (detalhe ~ /^[^=]+=$/) {
        return
    }

    # 3. Stores 1st detail and joins the follwing ones with the separator defined
    #    in the BEGIN section of the awk script
    if (type_detail == "_") {
        type_detail = detalhe
    } else {
        type_detail = type_detail SEP detalhe
    }
}

{
    # --- Checks if we are still in the same variable_id ---
    if (NR == 1) {
        reset_vars($1)
    } else if ($1 ~ /variable_id=/ && $1 != id) {
        print id, name, desc, type, type_detail
        reset_vars($1)
    }

    # --- 1. NAME ---
    if ($2 ~ /^name=/) {
        if ($2 == "name=") {
            name = "name=null"
        } else {
            name = $2
        }
    }

    # --- 2. DESCRIPTION ---
    else if ($2 ~ /^description=/) {
        if ($2 == "description=") {
            desc = "description=null"
        } else {
            desc = $2
        }
    }

    # --- 3. TYPE + eventual details in the same line ($3, $4, ...) ---
    else if ($2 ~ /^type=/) {
        if ($2 == "type=") {
            # "type=null" only if we havent catch any valid type before
            if (type == "_") {
                type = "type=null"
            }
        } else {
            type = $2
        }

        # Goes through all extra columns after $2 (ex: unit=, logical_min=,
        # logical_max=, comment=, coll_interval=, value[code:...], etc.)
        for (i = 3; i <= NF; i++) {
            add_detail($i)
        }
    }

    # --- 4. Isolated details in column $2 ---
    # catches any "key=value" ou "value[code:...]" that doesnt have "type=" before it
    else if ($2 ~ /^value\[code:/ || $2 ~ /^[^=]+=/) {
        add_detail($2)
    }
}

END {
    # Prints last record
    if (NR > 0) {
        print id, name, desc, type, type_detail
    }
}'								> $tmp-UNIFORM_DATA_DICT
# 1:id 2:name 3:description 4:type 5:values


# == Makes the dataset

# removes the tag from the "id" field
fsed "s/variable_id=//1" $tmp-UNIFORM_DATA_DICT		| 

# joins this data with the data retrieved from the json files (master file) to add the units to each record. 
# if a record doesn't have a matching record in the master file, then a "_" is placed on it's place
msort key=1 							| 

# Joins with VARIABLE_UNITS
join2 +variable_units=null key=1 $lv2d/JSON_VARIABLES/VARIABLE_UNITS |
# 1:id 2:variable_units=units 3:name 4:description 5:type=enumerated_integer 6:values

# Removes outliers that have variable_units badly formatted from origin (eg: phv00417042.v1, phv00494502.v1)
awk '{
	if (NF==7){
		print $1, "variable_units=Not_Provided", $4, $5, $6, $7;
	}
	else if(NF==8){
		print $1, "variable_units=Not_Provided", $5, $6, $7, $8;
	} else {
		print $0;
	}
}' 								|

# Joins with REF_VARIABLE_STUDY to get the study id before joining with the other tags	
join1 key=1 $lv2d/JSON_VARIABLES/REF_VARIABLE_STUDY 		|
# 1:id 2:study_id 3:variable_units=units 4:name 5:description 6:type=enumerated_integer 7:values

self 2 1 3/NF							|
# 1:study_id 2:id 3:variable_units=units 4:name 5:description 6:type=enumerated_integer 7:values
msort key=1 							|
# Joins with STUDY_MAIN_DISEASE
join2 +study_main_disease=null key=1 $lv2d/JSON_VARIABLES/STUDY_MAIN_DISEASE |
# 1:study_id 2:study_main_disease=disease 3:id 4:variable_units=units 5:name 6:description 7:type=enumerated_integer 8:values

# Joins with STUDY_DISEASES_MESH_NAMES
join2 +study_disease_mesh_name=null key=1 $lv2d/JSON_VARIABLES/STUDY_DISEASE_MESH_NAMES |
# 1:study_id 2:study_disease_mesh_name=values 3:study_main_disease=disease 4:id 5:variable_units=units 6:name 7:description
# 8:type=enumerated_integer 9:values

self 4 1 2 3 5/NF						|
# 1:id 2:study_id 3:study_disease_mesh_name=values 4:study_main_disease=disease 5:variable_units=units 6:name 7:description
# 8:type=enumerated_integer 9:values

# Joins with REF_PHT_STUDY to extract the pht file reference before joining with the study description
msort key=1							|
join2 +null key=1 $lv2d/JSON_VARIABLES/REF_PHT_STUDY		|
# 1:id 2:pht_id 3:study_id 4:study_disease_mesh_name=values 5:study_main_disease=disease 6:variable_units=units 7:name
# 8:description 9:type=enumerated_integer 10:values

self 2 1 3/NF							|
# 1:pht_id 2:id 3:study_id 4:study_disease_mesh_name=values 5:study_main_disease=disease 6:variable_units=units 7:name
# 8:description 9:type=enumerated_integer 10:values

msort key=1 							|
# Joins with STUDY_DESCRIPTION
join2 +study_description=null key=1 $lv2d/JSON_VARIABLES/DATASET_DESCRIPTION |
# 1:pht_id 2:study_description=value 3:id 4:study_id 5:study_disease_mesh_name=values 6:study_main_disease=disease
# 7:variable_units=units 8:name 9:description 10:type=enumerated_integer 11:values

# reorders the record and cleans each field removing the tag information
self 3 8 9 7 11 6 5 2 						|
# 1:id 2:name 3:description 4:units 5:values 6:study_main_disease=disease 7:study_disease_mesh_name=values 
# 8:study_description=value

sed -E 's/_value\[code:([^]]+)\]=/,_\1=/g; s/value\[code:([^]]+)\]=/\1=/g' |
fsed -e "s/^study_description=/DatasetDescription /8" 	| 
fsed -e "s/^study_disease_mesh_name=/StudyDiseaseMeshNames /7" | 
fsed -e "s/^study_main_disease=/StudyDiseaseContext /6" 	| 
fsed -e "s/^variable_units=/Units /4" 			| 
fsed -e "s/^description=/VariableDescription /3" 		|
fsed -e "s/^name=/OriginalVarname /2" 			|
# 1:id 2:tag_name 3:name 4:tag_description 5:description 6:tag_units 7:units 8:values 9:tag_study_disease 10:study_disease
# 11:tag_disease_mesh_names 12:disease_mesh_names 13:tag_dataset_description 14:dataset_description

# prepares the final record format
awk '{
	text="[Study_context:" $12 "]_[Dataset:" $14 "]_" $3 ":" $5 "._Values:_" $8;
	
	if($7 == "Not_Provided") {
		$7 = "null"
	}
	
	print $1, $2, $3;
	print $1, $4, $5;
	print $1, $6, $7;
	print $1, "EncodedValues", $8;
	print $1, $9, $10;
	print $1, $11, $12;
	print $1, $13, $14;
	print $1, "AiInputText", text;
}' 								|

# adds the "@@@" tag that will be used in the wjson command to generate the final json file for the dataset
sed 's/ /@@@/1' 						|
wjson -p@@@							> $lv3d/TASK1_ALL_DATASET_3OP.json

#
####

#### END PROCESSING
#
rm -rf $tmp-*

#!/bin/bash

##########################################
# program name  : L3MAKE.GENERATE_FULL_DATASET_1OP.sh
#
# usage         : L3MAKE.GENERATE_FULL_DATASET_1OP.sh
#
# description   : Joins only information from all data_dicts that contains values stored as "value[code:XXX]"
#		   with just the basic json_variables data in a single uniform dataset in json format. 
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

rm -f $tmpd/*

# == standardizes the ALL_DATA_DICTS file so that it has all relevant information in 5 field records
cat $lv2d/PHENO_DATASETS/ALL_DATA_DICTS			|
# deletes all lines that do not start with "variable_id=".
# this is required because some lines start with blank spaces and have content that is not relevant.
sed '/^variable_id=/!d' 					|

# standardizes fields and keeps only the ones that have values stored as "value[code:XXX]"
awk '
function reset_vars(new_id) {
    id = new_id
    name = "_"
    desc = "_"
    type = "_"
    type_detail = "_"
}

{
	if (NR == 1){
		reset_vars($1)
	} else if (id != $1) {
		print id, name, desc, type, type_detail;
		reset_vars($1)
	}
	
	if (id == $1 && $2 ~ /^name=/){
		## for the case where there is no value for the tag
		if ($2 == "name="){
			name=$2"null"
		} else {
			name=$2
		}
	} else if (id == $1 && $2 ~ /^description=/){
		## for the case where there is no value for the tag
		if ($2 == "description="){
			desc=$2"null"
		} else {
			desc=$2
		}
	} else if (id == $1 && $2 ~ /^type=/){
		## for the case where there is no value for the tag
		if ($2 == "type="){
			type=$2"null"
		} else {
			type=$2
		}
		
		if (NF > 2 && type_detail == "_"){
			if ( $3 ~ "value\[code\:"){
				type_detail=$3
			}
		} else if (NF > 2 && $3 ~ /value\[code\:/){
			type_detail=type_detail "_" $3
		}
	} else if (id == $1 && $2 ~ /^value\[code\:/){
		if (type_detail == "_"){
			type_detail=$2
		} else {
			type_detail=type_detail "_" $2
		}
	} 
	
} END {print id, name, desc, type, type_detail;}'		|
# 1:id 2:name 3:description 4:type 5:values

# deletes the records that don't have values, i.e. = "_"
delr 5 '_' 							> $tmp-UNIFORM_DATA_DICT
# 1:id 2:name 3:description 4:type 5:values


# == Makes the dataset

# removes the tag from the "id" field
fsed "s/variable_id=//1" $tmp-UNIFORM_DATA_DICT		| 

# joins this data with the data retrieved from the json files (master file) to add the units to each record. 
# if a record doesn't have a matching record in the master file, then a "_" is placed on it's place
msort key=1 							| 
join2 +variable_units=null key=1 $lv2d/JSON_VARIABLES/VARIABLE_UNITS |
# 1:id 2:variable_units=units 3:name 4:description 5:type=enumerated_integer 6:values

# reorders the record and cleans each field removing the tag information
self 1 3 4 2 6 						|
# 1:id 2:name 3:description 4:units 5:values
sed -E 's/_value\[code:([^]]+)\]=/,_\1=/g; s/value\[code:([^]]+)\]=/\1=/g' |
fsed -e "s/^variable_units=/Units /4" 			| 
fsed -e "s/^description=/VariableDescription /3" 		|
fsed -e "s/^name=/OriginalVarname /2" 			|
# 1:id 2:tag_name 3:name 4:tag_description 5:description 6:tag_units 7:units 8:values

# prepares the final record format
awk '{
	text=$3 ":" $5 "._Values:_" $8;
	
	if($7 == "Not_Provided") {
		$7 = "null"
	}
	
	print $1, $2, $3;
	print $1, $4, $5;
	print $1, $6, $7;
	print $1, "EncodedValues", $8;
	print $1, "AiInputText", text;
}' 								|

# adds the "@@@" tag that will be used in the wjson command to generate the final json file for the dataset
sed 's/ /@@@/1' 						|
wjson -p@@@							> $lv3d/TASK1_ALL_DATASET_1OP.json

#
####

#### END PROCESSING
#
rm -rf $tmp-*

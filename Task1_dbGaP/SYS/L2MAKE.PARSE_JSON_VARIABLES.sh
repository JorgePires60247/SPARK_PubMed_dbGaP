#!/bin/bash

##########################################
# program name  : L2MAKE.PARSE_JSON_VARIABLES.sh
#
# usage         : L2MAKE.PARSE_JSON_VARIABLES.sh
#
# description   : Parses the json files from the json variables folders of each dataset
#
# creation date : 2026/11/11
# author        : LasigeBioTM
#
##########################################

#### INITIAL SETUP
#
# Loads DIRECTORIES FILE
SCRIPT_LOC=$(readlink -f "$0" | rev | cut -d'/' -f2- | rev)

DIRECTORIES_FILE="$SCRIPT_LOC/DIRECTORIES" # full path to DIRECTORIES FILE

[ ! -s "$DIRECTORIES_FILE" ] && exit 1

source "$DIRECTORIES_FILE"
#
####

#### ADITIONAL FUNCTIONS
#
processar_lote() {
    for file in "$@"; do

        file_name="${file##*/}"
        p1="${file_name%%.*}"
        resto="${file_name#*.}"
        variable_id="${p1}.${resto%%.*}"

        rjson "$file" | awk -v id="$variable_id" '{sub(/^[^ ]+ /, ""); print id, $0}'
        # 1:id 2:info 3:value
    done
}

extrai_relacao_phv_pht() {
    for file in "$@"; do

        file_name="${file##*/}"
        p1="${file_name%%.*}"
        resto="${file_name#*.}"
        variable_id="${p1}.${resto%%.*}"

        rjson "$file" | 
        awk -v id="$variable_id" '{
        	if($1 == "fields" && $2 == "dataset_accession"){
        		split($3, a, ".")
			$3 = a[1] "." a[2]
        		print $3, id;
        	}
        }'
        # 1:pht_ref 2:id
    done
}

processar_estudos() {
    local out_file="$1"
    shift

    for file in "$@"; do
        file_name="${file##*/}"
        p1="${file_name%%.*}"
        resto="${file_name#*.}"
        study_id="${p1}.${resto%%.*}"

        rjson "$file" | awk -v id="$study_id" '
        {
            sub(/^[^ ]+[[:space:]]*/, "")
            if (NF == 0) next

            if ($1 == "study_disease_mesh_name" || $1 == "disease_mesh_name_clean" || $1 == "study_main_disease") {
                if (type == $1) {
                    list_terms = (list_terms != "" ? list_terms ";" $NF : $NF)
                } else {
                    if (list_terms != "") {
                        print id, type "=" list_terms
                    }
                    type = $1
                    list_terms = $NF
                }
            } else if (list_terms != "") {
                print id, type "=" list_terms
                type = ""
                list_terms = ""
            }
        }
        END {
            if (list_terms != "") {
                print id, type "=" list_terms
            }
        }'
        # 1:id 2:info=list_values
    done >> "$out_file"
}


processar_datasets() {
    for file in "$@"; do
        file_name="${file##*/}"
        p1="${file_name%%.*}"
        resto="${file_name#*.}"
        dataset_id="${p1}.${resto%%.*}"

        rjson "$file" | awk -v id="$dataset_id" '
        {
            sub(/^[^ ]+[[:space:]]*/, "")
            if ($1 == "description") {
                print id, "study_description=" $2
            }
        }'
        # 1:id 2:study_description=value
    done
}

export -f processar_lote processar_estudos processar_datasets extrai_relacao_phv_pht
#
####

#### DATA PROCESSING 
#
if ! [ -d "$lv2d/JSON_VARIABLES" ]; then
	mkdir -p "$lv2d/JSON_VARIABLES"
fi

# == ALL_VARIABLES_DATA
if ! [ -s "$lv2d/JSON_VARIABLES/ALL_VARIABLES_DATA" ]; then
	echo "Creating $lv2d/JSON_VARIABLES/ALL_VARIABLES_DATA..."
	
	find "$lv1d/dbgap/studies" -mindepth 3 -maxdepth 3 -path "*/variables/*.json" -type f -print0 > "$lv2d/JSON_VARIABLES/list_variables_jsons.nul"

	xargs -0 -n 2000 -P "$(nproc)" bash -c 'processar_lote "$@"' _ < "$lv2d/JSON_VARIABLES/list_variables_jsons.nul" > "$lv2d/JSON_VARIABLES/ALL_VARIABLES_DATA"
	# 1:id 2:info 3:value
else
	echo "File $lv2d/JSON_VARIABLES/ALL_VARIABLES_DATA already exists! Skipping file creation process..."
fi


# == VARIABLE_UNITS
if ! [ -s "$lv2d/JSON_VARIABLES/VARIABLE_UNITS" ]; then
	echo "Creating $lv2d/JSON_VARIABLES/VARIABLE_UNITS file..."
	# Filtra NF > 2 e tag "variable_units", e substitui o 2.º espaço por "=" numa única passagem
	awk 'NF > 2 && $2 == "variable_units" { sub(/^[^ ]+ [^ ]+ /, $1 " " $2 "="); print }' "$lv2d/JSON_VARIABLES/ALL_VARIABLES_DATA" |
	msort key=1 > "$lv2d/JSON_VARIABLES/VARIABLE_UNITS"
	# 1:record_id 2:variable_units=units
else
	echo "File $lv2d/JSON_VARIABLES/VARIABLE_UNITS already exists! Skipping file creation process..."
fi


# == DISEASE MESH NAMES
if ! [ -s "$lv2d/JSON_VARIABLES/STUDY_DISEASE_MESH_NAMES" ] && ! [ -s "$lv2d/JSON_VARIABLES/DISEASE_MESH_NAMES_CLEAN" ] && ! [ -s "$lv2d/JSON_VARIABLES/STUDY_MAIN_DISEASE" ]; then
	echo "Processing json study phs files to extract disease mesh names..."

	tmp_dir=$(mktemp -d)
	export tmp_dir

	# Cada worker paralelo escreve isoladamente no seu ficheiro batch.$$ (evita colisões > 4096 bytes)
	find "$lv1d/dbgap/studies" -type f -name "phs*.json" -print0 |
	xargs -0 -n 200 -P "$(nproc)" bash -c 'processar_estudos "$tmp_dir/batch.$$" "$@"' _

	# Consolida, ordena e distribui pelos ficheiros finais
	cat "$tmp_dir"/batch.* |
	msort key=1 |
	awk -v f1="$lv2d/JSON_VARIABLES/STUDY_DISEASE_MESH_NAMES" \
	    -v f2="$lv2d/JSON_VARIABLES/DISEASE_MESH_NAMES_CLEAN" \
	    -v f3="$lv2d/JSON_VARIABLES/STUDY_MAIN_DISEASE" '
	BEGIN { printf "" > f1; printf "" > f2; printf "" > f3 }
	$2 ~ /^study_disease_mesh_name=/ { print > f1 }
	$2 ~ /^disease_mesh_name_clean=/ { print > f2 }
	$2 ~ /^study_main_disease=/ { print > f3 }
	'

	rm -rf "$tmp_dir"
	# 1:id 2:info=list_values
else
	echo "File $lv2d/JSON_VARIABLES/STUDY_DISEASE_MESH_NAMES, $lv2d/JSON_VARIABLES/DISEASE_MESH_NAMES_CLEAN and  $lv2d/JSON_VARIABLES/STUDY_MAIN_DISEASE already exists! Skipping file creation process..."
fi


# == DATASET_DESCRIPTION
if ! [ -s "$lv2d/JSON_VARIABLES/DATASET_DESCRIPTION" ]; then
	echo "Processing json study pht files to extract dataset descriptions..."

	find "$lv1d/dbgap/studies" -mindepth 3 -maxdepth 3 -path "*/pheno_datasets/pht*.json" -type f -print0 > "$lv2d/JSON_VARIABLES/list_pht_jsons.nul"

	xargs -0 -n 2000 -P "$(nproc)" bash -c 'processar_datasets "$@"' _ < "$lv2d/JSON_VARIABLES/list_pht_jsons.nul" | 
	msort key=1/2 | uniq 					> "$lv2d/JSON_VARIABLES/DATASET_DESCRIPTION"
	# 1:id 2:study_description=value
else
	echo "File $lv2d/JSON_VARIABLES/DATASET_DESCRIPTION already exists! Skipping file creation process..."
fi


# == REF_VARIABLE_STUDY and REF_PHT_STUDY
if ! [ -s "$lv2d/JSON_VARIABLES/REF_VARIABLE_STUDY" ] || ! [ -s "$lv2d/JSON_VARIABLES/REF_PHT_STUDY" ]; then
	echo "Creating REF_VARIABLE_STUDY and REF_PHT_STUDY files..."
	
	# creates file with variable file ref and study ref
	awk -F'/' 'BEGIN { RS = "\0" }
	NF >= 3 {
	    split($(NF-2), s, ".")
	    split($NF, v, ".")
	    print v[1] "." v[2], s[1] "." s[2] 
	}' "$lv2d/JSON_VARIABLES/list_variables_jsons.nul" 	|
	msort key=1/2 | uniq 					> $lv2d/JSON_VARIABLES/REF_VARIABLE_STUDY
	# 1:variable_file_ref 2:study_ref

	xargs -0 -n 2000 -P "$(nproc)" bash -c 'extrai_relacao_phv_pht "$@"' _ < "$lv2d/JSON_VARIABLES/list_variables_jsons.nul" |
	msort key=1 | uniq					> $tmp-relacao_phv_pht
	# 1:pht_ref 2:id
	
	# creates file with pht file ref and study ref 
	awk -F'/' 'BEGIN { RS = "\0" }
	NF >= 3 {
	    split($(NF-2), s, ".")
	    split($NF, v, ".")
	    print v[1] "." v[2], s[1] "." s[2]
	}' "$lv2d/JSON_VARIABLES/list_pht_jsons.nul" 		|
	msort key=1/2 | uniq					> $tmp-relacao_study_pht
	# 1:pht_file_ref 2:study_ref
	
	join1 key=1 $tmp-relacao_study_pht $tmp-relacao_phv_pht  |
	# 1:pht_file_ref 2:study_ref 3:id
	self 3 1						|
	# 1:id 2:pht_file_ref
	msort key=1						|
	uniq 							> $lv2d/JSON_VARIABLES/REF_PHT_STUDY
	# 1:pht_file_ref 2:id
	
else
	echo "Files $lv2d/JSON_VARIABLES/REF_VARIABLE_STUDY and $lv2d/JSON_VARIABLES/REF_PHT_STUDY already exists! Skipping file creation process..."
fi


cat $lv2d/JSON_VARIABLES/ALL_VARIABLES_DATA | 
awk '$1 ~/phv/ && $2 ~ /^ontology(_id|_info_combo|_name)?$/ {
    key = $1 " " $2
    if (key == prev_key) {
        val = val ";_" $NF
        multi = 1
    } else {
        if (prev_key != "") {
            print prev_key, (multi ? val ";" : val)
        }
        prev_key = key
        val = $NF
        multi = 0
    }
}
END {
    if (prev_key != "") {
        print prev_key, (multi ? val ";" : val)
    }
}' 			|
msort key=1		|
sed 's/ /@@@/1'	|
wjson -p@@@		> $lv2d/JSON_VARIABLES/ONTOLOGY_INFO_VARIABLES.json

#
####

#### END PROCESSING
#
rm -rf $tmp-*

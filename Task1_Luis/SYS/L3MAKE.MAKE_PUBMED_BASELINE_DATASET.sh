#!/bin/bash

##########################################
# program name  : L3MAKE.MAKE_PUBMED_BASELINE_DATASET.sh
#
# usage         : L3MAKE.MAKE_PUBMED_BASELINE_DATASET.sh
#
# description   : Makes the dataset file PUBMEB_BASELINE.jsonl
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
# == NORMALIZES EACH CONVERTED TXT FILE
for file in $lv2d/*; do
	file_name=$(basename $file .txt)
	echo "Parsing $file_name" ### DEBUG
	
	# removes the first to tags so that the process can be cleaner
	delf 1 2 $file					|
	# uses a set of rules to normalize and extract relevant information
	awk -v source="${file_name}" 'BEGIN{
		pmid="_"
	}
	
	function reset_vars(new_id) {
    		title="_"
		abstract="_"
		doi="_"
		date="_"
		journal="_"
		pubtype="_"
		status="_"
		
		split($1, id, "=")
		pmid=id[2]
	}
	function format_date(y, m, d) {
    		if (y == "") return "NULL"
    		return y "-" (m != "" ? sprintf("%02d", m) : "01") "-" (d != "" ? sprintf("%02d", d) : "01")
	}
	{
		if ($1 ~ /PMID/ && pmid == "_"){
			reset_vars($1)
		} else if ($1 ~ /PMID/ && pmid != "_") {
			date = format_date(year, month, day)
			
			print pmid, title, abstract, doi, date, journal, pubtype, status, source;
			reset_vars($1)
		}
		
		if(NF >= 2 && $2 ~ /ArticleTitle/){
			# We use index function to split only by the first "=" sign in case there more
			pos = index($2, "=") 
			title = substr($2, pos + 1)
		} else if(NF >= 3 && $3 ~ /AbstractText/){
			# We do the same for the abstract text
			pos = index($3, "=") 
			abstract = substr($3, pos + 1)
		} else if(NF >= 2 && $2 ~ /ArticleId\[IdType:doi\]/){
			split($2, aux, "=")
			doi = aux[2]
		} else if(NF >= 2 && $2 == "PubMedPubDate[PubStatus:pubmed]"){
			split($3, aux, "=")
			if (aux[1] == "Year"  && aux[2] != "") year  = aux[2]
			if (aux[1] == "Month" && aux[2] != "") month = aux[2]
			if (aux[1] == "Day"   && aux[2] != "") day   = aux[2]
			
		} else if(NF >= 2 && $2 == "Journal" && $3 ~ /Title/){
			split($3, aux, "=")
			journal = aux[2]
		} else if(NF >= 2 && $2 == "PublicationTypeList"){
			split($3, aux, "=")
			
			if(pubtype == "_"){
				pubtype = aux[2]
			} else {
				pubtype = pubtype ";" aux[2]
			}
		} else if(NF >= 1 && $1 ~ /PublicationStatus/){
			split($1, aux, "=")
			status = aux[2]
		}
	}
	END{
		if(pmid != "_"){
			date = format_date(year, month, day)
			
			print pmid, title, abstract, doi, date, journal, pubtype, status, source;
		}
	}'						|
	# 1:PMID 2:TITLE 3:ABSTRACT 4:DOI 5:DATE 6:JOURNAL 7:PUBLICATION_TYPE 8:PUBLICATION_STATUS 9:SOURCE_FILE_NAME
	
	# sorts by pmid
	msort key=1					>> $tmp-UNIFORM_PMID_INFO
done

# == GENERATES THE JSONL FILE
echo "Generating jsonl file..."

awk '
function json_val(s) {
	if (s == "_" || s == "" || s == "NULL") return "null"
	gsub(/_/, " ", s)
	gsub(/\\/, "\\\\", s)
	gsub(/"/, "\\\"", s)
	gsub(/\t/, "\\t", s)
	gsub(/\r/, "", s)
	return "\"" s "\""
}

{
    printf "{\"pmid\":%s,\"title\":%s,\"abstract\":%s,\"doi\":%s,\"pubmedDate\":%s,\"journal\":%s,\"publicationType\":%s,\"publicationStatus\":%s,\"sourceFile\":%s}\n",
        json_val($1),
        json_val($2),
        json_val($3),
        json_val($4),
        json_val($5),
        json_val($6),
        json_val($7),
        json_val($8),
        json_val($9)
}' $tmp-UNIFORM_PMID_INFO				> $lv3d/PUBMED_BASELINE.jsonl
# 1:PMID 2:TITLE 3:ABSTRACT 4:DOI 5:DATE 6:JOURNAL 7:PUBLICATION_TYPE 8:PUBLICATION_STATUS 9:SOURCE_FILE_NAME

#
####

#### END PROCESSING
#
rm -rf $tmp-*

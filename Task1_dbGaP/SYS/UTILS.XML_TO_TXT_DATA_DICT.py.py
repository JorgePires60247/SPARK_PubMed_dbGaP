# -*- coding: utf-8 -*-
##########################################
# program name  : UTILS.XML_TO_TXT_DATA_DICT.py
#
# usage         : UTILS.XML_TO_TXT_DATA_DICT.py -in <XML_INPUT_FILE> -out <TXT_OUTPUT_FILE>
#
# description   : Python script that converts data_dict XML files to txt 
#		   The script requires that both flags are filled with the paths
#		   to the corresponding files: 
#			>  -in : Path to XML data_dict input file
#			>  -out: Path to TXT output file
#
# creation date : 2026/11/11
# author        : LasigeBioTM
#
##########################################

import argparse
import xml.etree.ElementTree as ET

def xml_para_txt_expandido(entrada, saida):
    tree = ET.parse(entrada)
    root = tree.getroot()
    
    with open(saida, "w", encoding="utf-8") as f_out:
        for var in root.findall('variable'):
            var_id = var.get('id', '').replace(" ", "_")
            
            # stores the type of the current variable
            tipo_atual = ""
            
            for child in var:
                tag = child.tag
                texto = child.text.strip().replace(" ", "_") if child.text else ""
                
                # Name and Description
                if tag in ['name', 'description']:
                    f_out.write(f"variable_id={var_id} {tag}={texto}\n")
                
                # "Type" tag logic
                elif tag == 'type':
                    tipo_atual = f"type={texto}"
                    f_out.write(f"variable_id={var_id} {tipo_atual}\n")
                
                # Remaining elements of the xml
                else:
                    prefixo_tipo = f" {tipo_atual}" if tipo_atual else ""
                    
                    if tag == 'value':
                        codigo = child.get('code', '').replace(" ", "_")
                        f_out.write(f"variable_id={var_id}{prefixo_tipo} {tag}[code:{codigo}]={texto}\n")
                    else:
                        f_out.write(f"variable_id={var_id}{prefixo_tipo} {tag}={texto}\n")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Converts a data_dict XML file to a simple text file in space separated format with an expanded structure.")
    
    # Flags
    parser.add_argument("-in", "--infile", required=True, help="XML input file path")
    parser.add_argument("-out", "--outfile", required=True, help="Output file path")
    
    args = parser.parse_args()
    
    xml_para_txt_expandido(args.infile, args.outfile)

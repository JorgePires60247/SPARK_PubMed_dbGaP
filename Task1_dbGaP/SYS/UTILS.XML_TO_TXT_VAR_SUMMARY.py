# -*- coding: utf-8 -*-
##########################################
# program name  : UTILS.XML_TO_TXT_VAR_SUMMARY.py
#
# usage         : UTILS.XML_TO_TXT_VAR_SUMMARY.py -in <XML_INPUT_FILE> -out <TXT_OUTPUT_FILE>
#
# description   : Python script that converts var_summary XML files to txt 
# 		   while keeping the tag hierarchy.
#		   The script requires that both flags are filled with the paths
#		   to the corresponding files: 
#			>  -in : Path to XML var_summary input file
#			>  -out: Path to TXT output file
#
# creation date : 2026/11/11
# author        : LasigeBioTM
#
##########################################

import xml.etree.ElementTree as ET
import argparse

def limpar_texto(texto):
    """Removes trailing spaces, leading spaces and replaces internal spaces by underscores"""
    if not texto:
        return ""
    return "_".join(texto.strip().split())

def processar_elemento(elemento, caminho_atual, f_out):
    tag = elemento.tag
    texto = limpar_texto(elemento.text)
    atributos = elemento.attrib
    filhos = list(elemento)

    # Case 1: Intermediate node with sub elements
    if filhos:
        if atributos:
            attrs_str = ",".join(f"{k}:{limpar_texto(v)}" for k, v in atributos.items())
            novo_caminho = f"{caminho_atual} {tag}[{attrs_str}]"
        else:
            novo_caminho = f"{caminho_atual} {tag}"
            
        for filho in filhos:
            processar_elemento(filho, novo_caminho, f_out)

    # Case 2: Leaf node
    else:
        # Subcase 2a: Has text (ex: <case>291</case> or <enum code="1" count="1054">New</enum>)
        if texto:
            if atributos:
                attrs_str = ",".join(f"{k}:{limpar_texto(v)}" for k, v in atributos.items())
                f_out.write(f"{caminho_atual} {tag}[{attrs_str}]={texto}\n")
            else:
                f_out.write(f"{caminho_atual} {tag}={texto}\n")
        
        # Subcase 2b: Doesn't have text, just attributes (ex: <stat n="1368" nulls="0"/>)
        elif atributos:
            for k, v in atributos.items():
                f_out.write(f"{caminho_atual} {tag} {k}={limpar_texto(v)}\n")

def xml_generico_para_txt(entrada, saida):
    tree = ET.parse(entrada)
    root = tree.getroot()

    with open(saida, "w", encoding="utf-8") as f_out:
        for var in root.findall('variable'):
            var_id = limpar_texto(var.get('id', 'sem_id'))
            prefixo = f"variable_id={var_id}"

            # Exports the remaining attributes from tag variable (var_name, calculated_type, units, etc.)
            for k, v in var.attrib.items():
                if k != 'id':
                    f_out.write(f"{prefixo} {k}={limpar_texto(v)}\n")

            # Goes recursively through the internal tree of the variable
            for child in var:
                processar_elemento(child, prefixo, f_out)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Converts a var_summary XML file to a simple text file in space separated format with an expanded structure.")
    parser.add_argument("-in", "--input", required=True, help="XML input file path")
    parser.add_argument("-out", "--output", required=True, help="Output file path")
    
    args = parser.parse_args()
    xml_generico_para_txt(args.input, args.output)

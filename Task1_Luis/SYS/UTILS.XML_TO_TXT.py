# -*- coding: utf-8 -*-
##########################################
# program name  : UTILS.XML_TO_TXT.py
#
# usage         : UTILS.XML_TO_TXT.py -in <XML_INPUT_DIR> -out <TXT_OUTPUT_DIR>
#
# description   : Python script that converts XML files to txt 
# 		   while keeping the tag hierarchy.
#		   The script requires that both flags are filled with the paths
#		   to the corresponding directories: 
#			>  -in : Path to XML input directory
#			>  -out: Path to TXT output directory
#
# creation date : 2026/11/11
# author        : LasigeBioTM
#
##########################################

import argparse
from pathlib import Path
import xml.etree.ElementTree as ET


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

    # Formats the current tab with attributes, if they exist
    if atributos:
        attrs_str = ",".join(f"{k}:{limpar_texto(v)}" for k, v in atributos.items())
        tag_formatada = f"{tag}[{attrs_str}]"
    else:
        tag_formatada = tag

    # Builds the tag path
    novo_caminho = f"{caminho_atual} {tag_formatada}".strip()

    # If the node has direct text
    if texto:
        f_out.write(f"{caminho_atual} {tag_formatada}={texto}\n".strip() + "\n")

    # If the node has children, it will keep going through the child tree, recursively
    if filhos:
        for filho in filhos:
            processar_elemento(filho, novo_caminho, f_out)
    # If it is a leaf node without attributes (ex: <ArticleIdList> empty or flags)
    elif not texto and atributos:
        for k, v in atributos.items():
            f_out.write(f"{caminho_atual} {tag} {k}={limpar_texto(v)}\n".strip() + "\n")


def xml_to_txt(input_dir, output_dir):
    # Ensures that the paths are valid and that the output directory exists
    input_path = Path(input_dir)
    output_path = Path(output_dir)
    output_path.mkdir(parents=True, exist_ok=True)

    for xml_file in sorted(input_path.glob("*.xml")):
        print(f"Processing: {xml_file.name}")
        output_file = output_path / (xml_file.stem + ".txt")

        try:
            tree = ET.parse(xml_file)
            root = tree.getroot()

            with output_file.open("w", encoding="utf-8") as out:
                for child in root:
                    processar_elemento(child, "", out)

            print(f"Saved: {output_file}")

        except ET.ParseError as e:
            print(f"XML parsing error in {xml_file.name}: {e}")

    print("Conversion completed!")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description="Converts XML files to txt while keeping the tag hierarchy."
    )

    # Flags
    parser.add_argument("-in", "--indir", required=True, help="Input directory that contains the XML files")
    parser.add_argument("-out", "--outdir", required=True, help="Output directory to store the converted files")

    args = parser.parse_args()
    
    xml_to_txt(args.indir, args.outdir)

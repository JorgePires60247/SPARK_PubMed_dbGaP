# -*- coding: utf-8 -*-
##########################################
# program name  : UTILS.GET_ARTICLES_FROM_PUBMED.py
#
# usage         : UTILS.GET_ARTICLES_FROM_PUBMED.py \
#				-in <PMCID_INPUT_FILE> \
#				-out <OUTPUT_FILE> \
#				-email <EMAIL_ADDRESS> \
#				-key <API_KEY> (optional)
#
# description   : Python script that extracts in batch a list of articles 
# 		   from PubMed.
#		   The script requires that the following flags are filled: 
#			>  -in   : Path to PMCIDs input file
#			>  -out  : Path to TXT output file with the article data
#			>  -email: Email address for the PubMed request
#			>  -key  : API key for the PubMed request (optional) 
#
# creation date : 2026/11/11
# author        : LasigeBioTM
#
##########################################

import sys
import time
import json
import argparse
import urllib.request
import urllib.parse
import xml.etree.ElementTree as ET


def clean_tab_val(val):
    """Normalizes to tabular format without spaces and line breaks."""
    if not val:
        return "_"
    cleaned = "_".join(str(val).split())
    return cleaned if cleaned else "_"

def get_text(elem):
    if elem is None:
        return None
    text = " ".join("".join(elem.itertext()).split())
    return text if text else None

def fetch_batch(batch_ids, email_addr, api_key):
    url = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi"
    numeric_ids = ",".join(pid.replace("PMC", "") for pid in batch_ids)
    params = {
        "db": "pmc",
        "id": numeric_ids,
        "retmode": "xml",
        "tool": "pmc_challenge_extractor",
        "email": email_addr
    }
    if api_key:
        params["api_key"] = api_key

    data = urllib.parse.urlencode(params).encode("utf-8")
    req = urllib.request.Request(url, data=data, method="POST")
    with urllib.request.urlopen(req, timeout=60) as resp:
        return resp.read()

def parse_article(article_elem):
    front = article_elem.find(".//front")
    body = article_elem.find(".//body")

    pmcid, pmid, doi = None, None, None
    if front is not None:
        for aid in front.findall(".//article-id"):
            id_type = aid.attrib.get("pub-id-type")
            val = (aid.text or "").strip()
            if id_type in ("pmc", "pmcid"):
                pmcid = val if val.startswith("PMC") else f"PMC{val}"
            elif id_type == "pmid":
                pmid = val
            elif id_type == "doi":
                doi = val

    title = get_text(front.find(".//title-group/article-title")) if front is not None else None
    journal = get_text(front.find(".//journal-title-group/journal-title")) if front is not None else None
    abstract = get_text(front.find(".//abstract")) if front is not None else None

    pub_date = None
    if front is not None:
        pdate = front.find(".//pub-date[@pub-type='epub']") or front.find(".//pub-date")
        if pdate is not None:
            y = get_text(pdate.find("year"))
            m = get_text(pdate.find("month")) or "01"
            d = get_text(pdate.find("day")) or "01"
            if y:
                pub_date = f"{y}-{m.zfill(2)}-{d.zfill(2)}"

    # Secções estruturadas do texto integral
    sections = []
    if body is not None:
        for sec in body.findall("./sec"):
            sec_title = get_text(sec.find("./title")) or "Untitled Section"
            paragraphs = [get_text(p) for p in sec.findall(".//p")]
            paragraphs = [p for p in paragraphs if p]
            if paragraphs:
                sections.append({
                    "section": sec_title,
                    "text": " ".join(paragraphs)
                })

        if not sections:
            paragraphs = [get_text(p) for p in body.findall(".//p")]
            paragraphs = [p for p in paragraphs if p]
            if paragraphs:
                sections.append({
                    "section": "Body",
                    "text": " ".join(paragraphs)
                })

    # Serializa sections preservando espaços internos com um marcador seguro (ex: ▁)
    if sections:
        sec_json = json.dumps(sections, ensure_ascii=False, separators=(",", ":"))
        sec_col = sec_json.replace(" ", "\u2581")
    else:
        sec_col = "_"

    # Ordem das colunas:
    # 1:pmcid 2:pmid 3:doi 4:title 5:abstract 6:sections 7:publication_date 8:journal
    row = [
        clean_tab_val(pmcid),
        clean_tab_val(pmid),
        clean_tab_val(doi),
        clean_tab_val(title),
        clean_tab_val(abstract),
        sec_col,
        clean_tab_val(pub_date),
        clean_tab_val(journal)
    ]
    return " ".join(row)

def setup_batch_process(input_file, output_file, email, key):
    with open(input_file, "r", encoding="utf-8") as f:
        pmcids = list(dict.fromkeys(line.strip() for line in f if line.strip()))

    print(f"Total distinct PMCIDs: {len(pmcids)}")
    batch_size = 200
    sleep_time = 0.15 if key else 0.4
    count = 0

    with open(output_file, "w", encoding="utf-8") as out:
        for i in range(0, len(pmcids), batch_size):
            batch = pmcids[i:i + batch_size]
            try:
                xml_bytes = fetch_batch(batch, email, key)
                root = ET.fromstring(xml_bytes)
                for art in root.findall(".//article"):
                    line = parse_article(art)
                    if not line.startswith("_ "):  # Ignora registos sem PMCID válido
                        out.write(line + "\n")
                        count += 1
                print(f"Progress: {min(i + batch_size, len(pmcids))}/{len(pmcids)} | Extracted: {count}")
            except Exception as e:
                print(f"Error in batch {i}-{i+batch_size}: {e}", file=sys.stderr)
            time.sleep(sleep_time)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description="Extracts data from a file containing a list of PMC IDs."
    )

    # Flags
    parser.add_argument("-in", "--infile", required=True, help="Input file containing the list of PMC article IDs")
    parser.add_argument("-out", "--outfile", required=True, help="Output file to store the extracted article data")
    parser.add_argument("-email", "--email", required=True, help="Email address for the request")
    parser.add_argument("-key", "--apikey", required=False, help="API key to allow additional request per second (optional)")
    
    args = parser.parse_args()
    
    setup_batch_process(args.infile, args.outfile, args.email, args.apikey)

#!/bin/bash
#
# program name  : _PROJECT_SETUP.sh
#
# usage         : _PROJECT_SETUP.sh
#
# description   : Downloads and installs Unicage Open Version commands and creates
#		   the folder structure for the dataset generation stage. 
#
# creation date : 2026/12/18
# author        : LasigeBioTM
#
#########################################

# === Project directory setup ===
# Capture absolute path to project directory 
target_root=$(readlink -f $0 | rev | cut -d'/' -f3- | rev)

# 1. Create the directory tree
mkdir -p "$target_root"/TMP \
         "$target_root"/DATA/{L1,L2,L3}

# TMP - Moves list of PMCIDs to download from SYS folder to DATA/L1
mv "$target_root"/SYS/Challenge_PMCIDs.txt "$target_root"/DATA/L1/Challenge_PMCIDs.txt

# 2. Generate DIRECTORIES file in SYS
cat << EOF > "$target_root/SYS/DIRECTORIES"
export LANG=en_US.UTF-8

baseFolder="$target_root"

lv1d=$baseFolder/DATA/L1
lv2d=$baseFolder/DATA/L2
lv3d=$baseFolder/DATA/L3

sysd=$baseFolder/SYS
tmpd=$baseFolder/TMP

tmp=$tmpd/tmp_$$
EOF

done

echo "Project folder structure setup complete!"


# === Downloads and installs Unicage Open Version ===
#
# Unicage Open Version is a set of Unicage commands that are freely distributed and that can 
# be easily installed on any machine with a Linux environment. 
# For the full Enterprise version of Unicage commands, please contact: info@unicage.com
# 
# If you want to know more about Unicage, our methodology and technology, 
# please visit our website at https://unicage.eu/

echo "Installing Unicage Open Version..."

# Clones the Github Repository
git clone https://github.com/Unicage-Portugal/Unicage-Open-Version.git

# Installs the Unicage Open Version commands in the default path /usr/local/bin
(cd ./Unicage-Open-Version ; sudo make install )

echo "Installation complete!"

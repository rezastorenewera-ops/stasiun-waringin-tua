cd /home/user/stasiun; python3 blender/s04_garments.py pants 2>&1 | grep -E "quadri|Error" ; python3 blender/s05_cloth.py pants && python3 blender/s05_cloth.py jacket; echo CLOTHDONE

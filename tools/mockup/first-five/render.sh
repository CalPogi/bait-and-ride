cd /tmp/f6; rm -rf fr; mkdir fr
for k in 0 1 2 3; do (START=$(python3 -c "print($k*13.2333333)") END=$(python3 -c "print(min(52.86,($k+1)*13.2333333))") SIZE=1600x720 node gshoot.js range fr > r$k.log 2>&1) & done; wait; echo done $(ls fr | wc -l)

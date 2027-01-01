a=(); for k in "$@"; do a+=(ref/s$k.jpg o$k.png); done; montage "${a[@]}" -tile 4x -geometry 500x+3+3 side.jpg

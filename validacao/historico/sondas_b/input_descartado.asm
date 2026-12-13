# dados estaticos: ultimo=15 argumentos=0..15
loadIM t61 155
jump main
main:
# reserva entrada main palavras=0
in t0
in t3
move t0 t3
out t0
_so_exit_main:
halt
# fim de função

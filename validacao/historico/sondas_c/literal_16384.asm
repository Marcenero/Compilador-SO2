# dados estaticos: ultimo=15 argumentos=0..15
loadIM t61 155
jump main
main:
# reserva entrada main palavras=0
loadIM t0 2
multi t0 t0 8192
out t0
_so_exit_main:
halt
# fim de função

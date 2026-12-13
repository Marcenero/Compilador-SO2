# dados estaticos: ultimo=103 argumentos=96..103
loadIM t61 191
jump main
main:
# reserva entrada main palavras=0
loadIM t0 21
out t0
loadIM t62 7
jump _so_exit_main
_so_exit_main:
syscall 4
# fim de função

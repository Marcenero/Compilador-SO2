# dados estaticos: ultimo=15 argumentos=0..15
loadIM t61 255
jump main
main:
# reserva entrada main palavras=0
loadIM t0 21
out t0
loadIM t62 7
jump _so_exit_main
loadIM t62 0
_so_exit_main:
syscall 4
# fim de função

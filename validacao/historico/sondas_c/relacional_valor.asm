# dados estaticos: ultimo=16 argumentos=0..15
loadIM t61 155
jump main
main:
# reserva entrada main palavras=0
# LOCAL x reservado em mem[16]
loadIM t0 2
loadIM t1 3
blt t0 t1 _L0
loadIM t3 0
jump _L1
_L0:
loadIM t3 1
_L1:
move t0 t3
store t0 16
load t0 16
out t0
_so_exit_main:
halt
# fim de função

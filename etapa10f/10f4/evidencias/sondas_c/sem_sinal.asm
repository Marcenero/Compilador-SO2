# dados estaticos: ultimo=16 argumentos=0..15
loadIM t61 155
jump main
main:
# reserva entrada main palavras=0
# LOCAL x reservado em mem[16]
loadIM t0 0
loadIM t1 1
sub t3 t0 t1
move t0 t3
store t0 16
load t0 16
loadIM t1 2
div t3 t0 t1
move t0 t3
out t0
load t0 16
loadIM t1 2
rem t3 t0 t1
move t0 t3
out t0
load t0 16
loadIM t1 0
bgt t0 t1 _L0
jump _L1
_L0:
loadIM t0 1
out t0
jump _L2
_L1:
loadIM t0 0
out t0
_L2:
_so_exit_main:
halt
# fim de função

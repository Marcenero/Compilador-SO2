# dados estaticos: ultimo=16 argumentos=0..15
loadIM t61 255
jump main
main:
# reserva entrada main palavras=0
# LOCAL n reservado em mem[16]
in t3
move t0 t3
store t0 16
load t0 16
loadIM t1 0
bne t0 t1 _L0
loadIM t0 10
out t0
loadIM t62 20
jump _so_exit_main
_L0:
load t0 16
loadIM t1 1
bne t0 t1 _L1
loadIM t0 11
out t0
loadIM t62 21
jump _so_exit_main
_L1:
loadIM t0 12
out t0
loadIM t62 0
_so_exit_main:
syscall 4
# fim de função

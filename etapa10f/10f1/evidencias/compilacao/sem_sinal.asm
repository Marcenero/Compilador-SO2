loadIM t61 155
jump main
main:
# LOCAL x reservado em mem[16]
loadIM t0 0
loadIM t1 1
sub t3 t0 t1
move t0 t3
store t0 16
load t0 16
loadIM t1 2
div t4 t0 t1
move t0 t4
out t0
load t0 16
loadIM t1 2
rem t5 t0 t1
move t0 t5
out t0
load t0 16
loadIM t1 0
bgt t0 t1 L0
jump L1
L0:
loadIM t0 1
out t0
jump L2
L1:
loadIM t0 0
out t0
L2:
# fim de função
halt

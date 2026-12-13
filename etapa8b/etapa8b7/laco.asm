loadIM t61 155
jump main
main:
# LOCAL i reservado em mem[16]
# LOCAL resultado reservado em mem[17]
loadIM t0 0
store t0 16
loadIM t0 0
store t0 17
L0:
load t0 16
loadIM t1 3
blt t0 t1 L1
jump L2
L1:
load t0 17
loadIM t1 2
add t3 t0 t1
move t0 t3
store t0 17
load t0 16
loadIM t1 1
add t4 t0 t1
move t0 t4
store t0 16
jump L0
L2:
# fim de função
halt

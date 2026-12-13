loadIM t61 155
jump main
main:
# LOCAL resultado reservado em mem[16]
loadIM t0 5
loadIM t1 3
blt t0 t1 L0
jump L1
L0:
loadIM t0 1
store t0 16
jump L2
L1:
loadIM t0 9
store t0 16
L2:
# fim de função
halt

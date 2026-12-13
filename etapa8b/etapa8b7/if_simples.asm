loadIM t61 155
jump main
main:
# LOCAL resultado reservado em mem[16]
loadIM t0 0
store t0 16
loadIM t0 2
loadIM t1 3
bge t0 t1 L0
loadIM t0 7
store t0 16
L0:
# fim de função
halt

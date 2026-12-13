loadIM t61 155
jump main
main:
# LOCAL reservado reservado em mem[16]
# LOCAL resultado reservado em mem[17]
loadIM t0 8
loadIM t1 3
add t3 t0 t1
move t0 t3
store t0 17
# fim de função
halt

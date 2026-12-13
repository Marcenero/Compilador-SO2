loadIM t61 155
jump main
main:
# LOCAL x reservado em mem[16]
# instrução não tratada: (?, t3, 2, 3)
move t0 t3
store t0 16
load t0 16
out t0
# fim de função
halt

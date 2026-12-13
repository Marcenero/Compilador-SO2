loadIM t61 155
jump main
dobro:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
load t0 16
load t1 16
add t3 t0 t1
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# arg0 = 6
loadIM t0 6
store t0 0
jal dobro
move t4 t62
move t62 t4
jump _so_exit_main
_so_exit_main:
syscall 4
# fim de função
halt

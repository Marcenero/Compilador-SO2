loadIM t61 155
jump main
inc:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
load t0 16
loadIM t1 1
add t3 t0 t1
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
chama:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[17]
load t0 0
store t0 17
# arg0 = n
load t0 17
store t0 0
load t0 17
storeI t0 t61
subi t61 t61 1
jal inc
addi t61 t61 1
loadI t0 t61
store t0 17
move t4 t62
move t62 t4
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# arg0 = 6
loadIM t0 6
store t0 0
jal chama
move t5 t62
move t62 t5
jump _so_exit_main
_so_exit_main:
syscall 4
# fim de função
halt

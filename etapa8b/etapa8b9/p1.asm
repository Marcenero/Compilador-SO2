loadIM t61 191
jump main
dobro:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[104]
load t0 96
store t0 104
load t0 104
load t1 104
add t3 t0 t1
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL resultado reservado em mem[105]
# arg0 = 9
loadIM t0 9
store t0 96
load t0 105
storeI t0 t61
subi t61 t61 1
jal dobro
addi t61 t61 1
loadI t0 t61
store t0 105
move t4 t62
move t0 t4
store t0 105
_so_exit_main:
syscall 4
# fim de função
halt

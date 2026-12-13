loadIM t61 155
jump main
fib:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
load t0 16
loadIM t1 1
bgt t0 t1 L0
load t62 16
addi t61 t61 1
loadI t63 t61
jumpR t63
L0:
load t0 16
loadIM t1 1
sub t3 t0 t1
# arg0 = t3
move t0 t3
store t0 0
load t0 16
storeI t0 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t0 t61
store t0 16
move t4 t62
load t0 16
loadIM t1 2
sub t5 t0 t1
# arg0 = t5
move t0 t5
store t0 0
load t0 16
storeI t0 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t0 t61
store t0 16
move t6 t62
move t0 t4
move t1 t6
add t7 t0 t1
move t62 t7
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
in t8
# arg0 = t8
move t0 t8
store t0 0
jal fib
move t9 t62
move t0 t9
out t0
# fim de função
halt

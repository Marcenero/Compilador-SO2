loadIM t61 155
jump main
fatorial:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
load t0 16
loadIM t1 1
beq t0 t1 L0
jump L1
L0:
loadIM t62 1
addi t61 t61 1
loadI t63 t61
jumpR t63
L1:
load t0 16
loadIM t1 1
sub t3 t0 t1
# arg0 = t3
move t0 t3
store t0 0
load t0 16
storeI t0 t61
subi t61 t61 1
jal fatorial
addi t61 t61 1
loadI t0 t61
store t0 16
move t4 t62
load t0 16
move t1 t4
mult t5 t0 t1
move t62 t5
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL n reservado em mem[17]
# LOCAL fat reservado em mem[18]
in t6
move t0 t6
store t0 17
# arg0 = n
load t0 17
store t0 0
load t0 18
storeI t0 t61
subi t61 t61 1
load t0 17
storeI t0 t61
subi t61 t61 1
jal fatorial
addi t61 t61 1
loadI t0 t61
store t0 17
addi t61 t61 1
loadI t0 t61
store t0 18
move t7 t62
move t0 t7
store t0 18
load t0 18
out t0
# fim de função
halt

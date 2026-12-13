loadIM t61 155
jump main
gcd:
storeI t63 t61
subi t61 t61 1
# PARAM u reservado em mem[16]
load t0 0
store t0 16
# PARAM v reservado em mem[17]
load t0 1
store t0 17
load t0 17
loadIM t1 0
beq t0 t1 L0
jump L1
L0:
load t62 16
addi t61 t61 1
loadI t63 t61
jumpR t63
L1:
load t0 16
load t1 17
div t3 t0 t1
move t0 t3
load t1 17
mult t4 t0 t1
load t0 16
move t1 t4
sub t5 t0 t1
# arg0 = v
load t0 17
store t0 0
# arg1 = t5
move t0 t5
store t0 1
load t0 17
storeI t0 t61
subi t61 t61 1
load t0 16
storeI t0 t61
subi t61 t61 1
jal gcd
addi t61 t61 1
loadI t0 t61
store t0 16
addi t61 t61 1
loadI t0 t61
store t0 17
move t6 t62
move t62 t6
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL x reservado em mem[18]
# LOCAL y reservado em mem[19]
in t7
move t0 t7
store t0 18
in t8
move t0 t8
store t0 19
# arg0 = x
load t0 18
store t0 0
# arg1 = y
load t0 19
store t0 1
load t0 19
storeI t0 t61
subi t61 t61 1
load t0 18
storeI t0 t61
subi t61 t61 1
jal gcd
addi t61 t61 1
loadI t0 t61
store t0 18
addi t61 t61 1
loadI t0 t61
store t0 19
move t9 t62
move t0 t9
out t0
# fim de função
halt

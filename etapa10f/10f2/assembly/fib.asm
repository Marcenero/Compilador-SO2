loadIM t61 155
jump main
fib:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
# LOCAL primeiro reservado em mem[17]
# LOCAL segundo reservado em mem[18]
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
load t0 18
storeI t0 t61
subi t61 t61 1
load t0 17
storeI t0 t61
subi t61 t61 1
load t0 16
storeI t0 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t0 t61
store t0 16
addi t61 t61 1
loadI t0 t61
store t0 17
addi t61 t61 1
loadI t0 t61
store t0 18
move t4 t62
move t0 t4
store t0 17
load t0 16
loadIM t1 2
sub t5 t0 t1
# arg0 = t5
move t0 t5
store t0 0
load t0 18
storeI t0 t61
subi t61 t61 1
load t0 17
storeI t0 t61
subi t61 t61 1
load t0 16
storeI t0 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t0 t61
store t0 16
addi t61 t61 1
loadI t0 t61
store t0 17
addi t61 t61 1
loadI t0 t61
store t0 18
move t6 t62
move t0 t6
store t0 18
load t0 17
load t1 18
add t7 t0 t1
move t62 t7
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL n reservado em mem[19]
# LOCAL resultado reservado em mem[20]
in t8
move t0 t8
store t0 19
load t0 19
loadIM t1 16
ble t0 t1 L1
jump L2
L1:
# arg0 = n
load t0 19
store t0 0
load t0 20
storeI t0 t61
subi t61 t61 1
load t0 19
storeI t0 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t0 t61
store t0 19
addi t61 t61 1
loadI t0 t61
store t0 20
move t9 t62
move t0 t9
store t0 20
load t0 20
out t0
jump L3
L2:
loadIM t0 8192
loadIM t1 8
mult t10 t0 t1
move t0 t10
loadIM t1 1
add t11 t0 t1
move t0 t11
out t0
L3:
# fim de função
halt

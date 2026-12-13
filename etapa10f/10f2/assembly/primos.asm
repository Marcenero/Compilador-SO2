loadIM t61 155
jump main
ehPrimo:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
# LOCAL d reservado em mem[17]
load t0 16
loadIM t1 2
bge t0 t1 L0
loadIM t62 0
addi t61 t61 1
loadI t63 t61
jumpR t63
L0:
loadIM t0 2
store t0 17
L1:
load t0 17
load t1 16
blt t0 t1 L2
jump L3
L2:
load t0 16
load t1 17
rem t3 t0 t1
move t0 t3
loadIM t1 0
bne t0 t1 L4
loadIM t62 0
addi t61 t61 1
loadI t63 t61
jumpR t63
L4:
load t0 17
loadIM t1 1
add t4 t0 t1
move t0 t4
store t0 17
jump L1
L3:
loadIM t62 1
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL n reservado em mem[18]
# LOCAL i reservado em mem[19]
# LOCAL quantidade reservado em mem[20]
in t5
move t0 t5
store t0 18
load t0 18
loadIM t1 128
ble t0 t1 L5
jump L6
L5:
loadIM t0 2
store t0 19
loadIM t0 0
store t0 20
L8:
load t0 19
load t1 18
ble t0 t1 L9
jump L10
L9:
# arg0 = i
load t0 19
store t0 0
load t0 20
storeI t0 t61
subi t61 t61 1
load t0 19
storeI t0 t61
subi t61 t61 1
load t0 18
storeI t0 t61
subi t61 t61 1
jal ehPrimo
addi t61 t61 1
loadI t0 t61
store t0 18
addi t61 t61 1
loadI t0 t61
store t0 19
addi t61 t61 1
loadI t0 t61
store t0 20
move t6 t62
move t0 t6
loadIM t1 1
bne t0 t1 L11
load t0 20
loadIM t1 1
add t7 t0 t1
move t0 t7
store t0 20
L11:
load t0 19
loadIM t1 1
add t8 t0 t1
move t0 t8
store t0 19
jump L8
L10:
load t0 20
out t0
jump L7
L6:
loadIM t0 8192
loadIM t1 8
mult t9 t0 t1
move t0 t9
loadIM t1 1
add t10 t0 t1
move t0 t10
out t0
L7:
# fim de função
halt

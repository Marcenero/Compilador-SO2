loadIM t61 155
jump main
somaAte:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
# LOCAL i reservado em mem[17]
# LOCAL soma reservado em mem[18]
loadIM t0 1
store t0 17
loadIM t0 0
store t0 18
L0:
load t0 17
load t1 16
ble t0 t1 L1
jump L2
L1:
load t0 18
load t1 17
add t3 t0 t1
move t0 t3
store t0 18
load t0 17
loadIM t1 1
add t4 t0 t1
move t0 t4
store t0 17
jump L0
L2:
load t62 18
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL n reservado em mem[19]
# LOCAL resultado reservado em mem[20]
in t5
move t0 t5
store t0 19
# arg0 = n
load t0 19
store t0 0
load t0 20
storeI t0 t61
subi t61 t61 1
load t0 19
storeI t0 t61
subi t61 t61 1
jal somaAte
addi t61 t61 1
loadI t0 t61
store t0 19
addi t61 t61 1
loadI t0 t61
store t0 20
move t6 t62
move t0 t6
store t0 20
load t0 20
out t0
# fim de função
halt

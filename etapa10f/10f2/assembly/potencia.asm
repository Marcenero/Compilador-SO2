loadIM t61 155
jump main
potencia:
storeI t63 t61
subi t61 t61 1
# PARAM base reservado em mem[16]
load t0 0
store t0 16
# PARAM expoente reservado em mem[17]
load t0 1
store t0 17
# LOCAL resultado reservado em mem[18]
# LOCAL i reservado em mem[19]
# LOCAL limite reservado em mem[20]
loadIM t0 1
store t0 18
load t0 17
loadIM t1 0
ble t0 t1 L0
load t0 16
loadIM t1 0
beq t0 t1 L1
jump L2
L1:
loadIM t0 0
store t0 18
jump L3
L2:
load t0 16
loadIM t1 1
ble t0 t1 L4
loadIM t0 8192
loadIM t1 8
mult t3 t0 t1
move t0 t3
store t0 20
load t0 20
loadIM t1 1
sub t4 t0 t1
load t0 20
loadIM t1 1
add t5 t0 t1
move t0 t4
move t1 t5
mult t6 t0 t1
move t0 t6
store t0 20
load t0 20
load t1 16
div t7 t0 t1
move t0 t7
store t0 20
loadIM t0 0
store t0 19
L5:
load t0 19
load t1 17
blt t0 t1 L6
jump L7
L6:
load t0 18
load t1 20
bgt t0 t1 L8
jump L9
L8:
loadIM t0 8192
loadIM t1 8
mult t8 t0 t1
move t0 t8
loadIM t1 1
add t9 t0 t1
move t0 t9
store t0 18
load t0 17
store t0 19
jump L10
L9:
load t0 18
load t1 16
mult t10 t0 t1
move t0 t10
store t0 18
load t0 19
loadIM t1 1
add t11 t0 t1
move t0 t11
store t0 19
L10:
jump L5
L7:
L4:
L3:
L0:
load t62 18
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL base reservado em mem[21]
# LOCAL expoente reservado em mem[22]
# LOCAL resultado reservado em mem[23]
in t12
move t0 t12
store t0 21
in t13
move t0 t13
store t0 22
# arg0 = base
load t0 21
store t0 0
# arg1 = expoente
load t0 22
store t0 1
load t0 23
storeI t0 t61
subi t61 t61 1
load t0 22
storeI t0 t61
subi t61 t61 1
load t0 21
storeI t0 t61
subi t61 t61 1
jal potencia
addi t61 t61 1
loadI t0 t61
store t0 21
addi t61 t61 1
loadI t0 t61
store t0 22
addi t61 t61 1
loadI t0 t61
store t0 23
move t14 t62
move t0 t14
store t0 23
load t0 23
out t0
# fim de função
halt

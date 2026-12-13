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
loadIM t0 1
store t0 18
loadIM t0 0
store t0 19
L0:
load t0 19
load t1 17
blt t0 t1 L1
jump L2
L1:
load t0 18
load t1 16
mult t3 t0 t1
move t0 t3
store t0 18
load t0 19
loadIM t1 1
add t4 t0 t1
move t0 t4
store t0 19
jump L0
L2:
load t62 18
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL base reservado em mem[20]
# LOCAL expoente reservado em mem[21]
# LOCAL resultado reservado em mem[22]
in t5
move t0 t5
store t0 20
in t6
move t0 t6
store t0 21
# arg0 = base
load t0 20
store t0 0
# arg1 = expoente
load t0 21
store t0 1
load t0 22
storeI t0 t61
subi t61 t61 1
load t0 21
storeI t0 t61
subi t61 t61 1
load t0 20
storeI t0 t61
subi t61 t61 1
jal potencia
addi t61 t61 1
loadI t0 t61
store t0 20
addi t61 t61 1
loadI t0 t61
store t0 21
addi t61 t61 1
loadI t0 t61
store t0 22
move t7 t62
move t0 t7
store t0 22
load t0 22
out t0
# fim de função
halt

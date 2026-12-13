loadIM t61 155
jump main
# GLOBAL_ARRAY vet reservado em mem[16..25]
busca:
storeI t63 t61
subi t61 t61 1
# PARAM_ARRAY a reservado em mem[26..26]
load t0 0
store t0 26
# PARAM tamanho reservado em mem[27]
load t0 1
store t0 27
# PARAM valor reservado em mem[28]
load t0 2
store t0 28
# LOCAL i reservado em mem[29]
loadIM t0 0
store t0 29
L0:
load t0 29
load t1 27
blt t0 t1 L1
jump L2
L1:
# t3 = a[i]
load t0 26
load t1 29
add t1 t0 t1
loadI t3 t1
move t0 t3
load t1 28
bne t0 t1 L3
load t62 29
addi t61 t61 1
loadI t63 t61
jumpR t63
L3:
load t0 29
loadIM t1 1
add t4 t0 t1
move t0 t4
store t0 29
jump L0
L2:
loadIM t62 11
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL i reservado em mem[30]
# LOCAL valor reservado em mem[31]
# LOCAL posicao reservado em mem[32]
loadIM t0 0
store t0 30
L4:
load t0 30
loadIM t1 10
blt t0 t1 L5
jump L6
L5:
in t5
# vet[i] = t5
loadIM t0 16
move t2 t5
load t1 30
add t1 t0 t1
storeI t2 t1
load t0 30
loadIM t1 1
add t6 t0 t1
move t0 t6
store t0 30
jump L4
L6:
in t7
move t0 t7
store t0 31
# arg0 = vet
loadIM t0 16
store t0 0
# arg1 = 10
loadIM t0 10
store t0 1
# arg2 = valor
load t0 31
store t0 2
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
jal busca
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t8 t62
move t0 t8
store t0 32
load t0 32
out t0
# fim de função
halt

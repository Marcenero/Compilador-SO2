loadIM t61 155
jump main
# GLOBAL_ARRAY vet reservado em mem[16..25]
minmax:
storeI t63 t61
subi t61 t61 1
# PARAM_ARRAY a reservado em mem[26..26]
load t0 0
store t0 26
# PARAM tamanho reservado em mem[27]
load t0 1
store t0 27
# LOCAL i reservado em mem[28]
# LOCAL menor reservado em mem[29]
# LOCAL maior reservado em mem[30]
# t3 = a[0]
load t0 26
loadD t3 t0 0
move t0 t3
store t0 29
# t4 = a[0]
load t0 26
loadD t4 t0 0
move t0 t4
store t0 30
loadIM t0 1
store t0 28
L0:
load t0 28
load t1 27
blt t0 t1 L1
jump L2
L1:
# t5 = a[i]
load t0 26
load t1 28
add t1 t0 t1
loadI t5 t1
move t0 t5
load t1 29
bge t0 t1 L3
# t6 = a[i]
load t0 26
load t1 28
add t1 t0 t1
loadI t6 t1
move t0 t6
store t0 29
L3:
# t7 = a[i]
load t0 26
load t1 28
add t1 t0 t1
loadI t7 t1
move t0 t7
load t1 30
ble t0 t1 L4
# t8 = a[i]
load t0 26
load t1 28
add t1 t0 t1
loadI t8 t1
move t0 t8
store t0 30
L4:
load t0 28
loadIM t1 1
add t9 t0 t1
move t0 t9
store t0 28
jump L0
L2:
load t0 29
out t0
load t0 30
out t0
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL i reservado em mem[31]
loadIM t0 0
store t0 31
L5:
load t0 31
loadIM t1 10
blt t0 t1 L6
jump L7
L6:
in t10
# vet[i] = t10
loadIM t0 16
move t2 t10
load t1 31
add t1 t0 t1
storeI t2 t1
load t0 31
loadIM t1 1
add t11 t0 t1
move t0 t11
store t0 31
jump L5
L7:
# arg0 = vet
loadIM t0 16
store t0 0
# arg1 = 10
loadIM t0 10
store t0 1
load t0 31
storeI t0 t61
subi t61 t61 1
jal minmax
addi t61 t61 1
loadI t0 t61
store t0 31
# fim de função
halt

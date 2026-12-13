loadIM t61 155
jump main
# GLOBAL_ARRAY vet reservado em mem[16..25]
minloc:
storeI t63 t61
subi t61 t61 1
# PARAM_ARRAY a reservado em mem[26..26]
load t0 0
store t0 26
# PARAM low reservado em mem[27]
load t0 1
store t0 27
# PARAM high reservado em mem[28]
load t0 2
store t0 28
# LOCAL i reservado em mem[29]
# LOCAL x reservado em mem[30]
# LOCAL k reservado em mem[31]
load t0 27
store t0 31
# t3 = a[low]
load t0 26
load t1 27
add t1 t0 t1
loadI t3 t1
move t0 t3
store t0 30
load t0 27
loadIM t1 1
add t4 t0 t1
move t0 t4
store t0 29
L0:
load t0 29
load t1 28
blt t0 t1 L1
jump L2
L1:
# t5 = a[i]
load t0 26
load t1 29
add t1 t0 t1
loadI t5 t1
move t0 t5
load t1 30
bge t0 t1 L3
# t6 = a[i]
load t0 26
load t1 29
add t1 t0 t1
loadI t6 t1
move t0 t6
store t0 30
load t0 29
store t0 31
L3:
load t0 29
loadIM t1 1
add t7 t0 t1
move t0 t7
store t0 29
jump L0
L2:
load t62 31
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
sort:
storeI t63 t61
subi t61 t61 1
# PARAM_ARRAY a reservado em mem[32..32]
load t0 0
store t0 32
# PARAM low reservado em mem[33]
load t0 1
store t0 33
# PARAM high reservado em mem[34]
load t0 2
store t0 34
# LOCAL i reservado em mem[35]
# LOCAL k reservado em mem[36]
load t0 33
store t0 35
L4:
load t0 34
loadIM t1 1
sub t8 t0 t1
load t0 35
move t1 t8
blt t0 t1 L5
jump L6
L5:
# LOCAL t reservado em mem[37]
# arg0 = a
load t0 32
store t0 0
# arg1 = i
load t0 35
store t0 1
# arg2 = high
load t0 34
store t0 2
load t0 37
storeI t0 t61
subi t61 t61 1
load t0 36
storeI t0 t61
subi t61 t61 1
load t0 35
storeI t0 t61
subi t61 t61 1
load t0 34
storeI t0 t61
subi t61 t61 1
load t0 33
storeI t0 t61
subi t61 t61 1
load t0 32
storeI t0 t61
subi t61 t61 1
jal minloc
addi t61 t61 1
loadI t0 t61
store t0 32
addi t61 t61 1
loadI t0 t61
store t0 33
addi t61 t61 1
loadI t0 t61
store t0 34
addi t61 t61 1
loadI t0 t61
store t0 35
addi t61 t61 1
loadI t0 t61
store t0 36
addi t61 t61 1
loadI t0 t61
store t0 37
move t9 t62
move t0 t9
store t0 36
# t10 = a[k]
load t0 32
load t1 36
add t1 t0 t1
loadI t10 t1
move t0 t10
store t0 37
# t11 = a[i]
load t0 32
load t1 35
add t1 t0 t1
loadI t11 t1
# a[k] = t11
load t0 32
move t2 t11
load t1 36
add t1 t0 t1
storeI t2 t1
# a[i] = t
load t0 32
load t2 37
load t1 35
add t1 t0 t1
storeI t2 t1
load t0 35
loadIM t1 1
add t12 t0 t1
move t0 t12
store t0 35
jump L4
L6:
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL i reservado em mem[38]
loadIM t0 0
store t0 38
L7:
load t0 38
loadIM t1 10
blt t0 t1 L8
jump L9
L8:
in t13
# vet[i] = t13
loadIM t0 16
move t2 t13
load t1 38
add t1 t0 t1
storeI t2 t1
load t0 38
loadIM t1 1
add t14 t0 t1
move t0 t14
store t0 38
jump L7
L9:
# arg0 = vet
loadIM t0 16
store t0 0
# arg1 = 0
loadIM t0 0
store t0 1
# arg2 = 10
loadIM t0 10
store t0 2
load t0 38
storeI t0 t61
subi t61 t61 1
jal sort
addi t61 t61 1
loadI t0 t61
store t0 38
loadIM t0 0
store t0 38
L10:
load t0 38
loadIM t1 10
blt t0 t1 L11
jump L12
L11:
# t15 = vet[i]
loadIM t0 16
load t1 38
add t1 t0 t1
loadI t15 t1
move t0 t15
out t0
load t0 38
loadIM t1 1
add t16 t0 t1
move t0 t16
store t0 38
jump L10
L12:
# fim de função
halt

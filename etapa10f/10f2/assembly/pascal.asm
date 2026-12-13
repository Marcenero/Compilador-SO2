loadIM t61 155
jump main
# GLOBAL_ARRAY linha reservado em mem[16..25]
pascal:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[26]
load t0 0
store t0 26
# LOCAL i reservado em mem[27]
# LOCAL j reservado em mem[28]
loadIM t0 0
store t0 27
L0:
load t0 27
loadIM t1 10
blt t0 t1 L1
jump L2
L1:
# linha[i] = 0
loadIM t0 16
loadIM t2 0
load t1 27
add t1 t0 t1
storeI t2 t1
load t0 27
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 27
jump L0
L2:
# linha[0] = 1
loadIM t0 16
loadIM t2 1
storeD t2 t0 0
loadIM t0 0
store t0 27
L3:
load t0 27
load t1 26
blt t0 t1 L4
jump L5
L4:
load t0 27
store t0 28
L6:
load t0 28
loadIM t1 0
bgt t0 t1 L7
jump L8
L7:
# t4 = linha[j]
loadIM t0 16
load t1 28
add t1 t0 t1
loadI t4 t1
load t0 28
loadIM t1 1
sub t5 t0 t1
# t6 = linha[t5]
loadIM t0 16
move t1 t5
add t1 t0 t1
loadI t6 t1
move t0 t4
move t1 t6
add t7 t0 t1
# linha[j] = t7
loadIM t0 16
move t2 t7
load t1 28
add t1 t0 t1
storeI t2 t1
load t0 28
loadIM t1 1
sub t8 t0 t1
move t0 t8
store t0 28
jump L6
L8:
loadIM t0 0
store t0 28
L9:
load t0 28
load t1 27
ble t0 t1 L10
jump L11
L10:
# t9 = linha[j]
loadIM t0 16
load t1 28
add t1 t0 t1
loadI t9 t1
move t0 t9
out t0
load t0 28
loadIM t1 1
add t10 t0 t1
move t0 t10
store t0 28
jump L9
L11:
load t0 27
loadIM t1 1
add t11 t0 t1
move t0 t11
store t0 27
jump L3
L5:
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# LOCAL n reservado em mem[29]
in t12
move t0 t12
store t0 29
load t0 29
loadIM t1 0
beq t0 t1 L12
jump L13
L12:
loadIM t0 8192
loadIM t1 8
mult t13 t0 t1
move t0 t13
loadIM t1 1
add t14 t0 t1
move t0 t14
out t0
jump L14
L13:
load t0 29
loadIM t1 10
ble t0 t1 L15
jump L16
L15:
# arg0 = n
load t0 29
store t0 0
load t0 29
storeI t0 t61
subi t61 t61 1
jal pascal
addi t61 t61 1
loadI t0 t61
store t0 29
jump L17
L16:
loadIM t0 8192
loadIM t1 8
mult t15 t0 t1
move t0 t15
loadIM t1 1
add t16 t0 t1
move t0 t16
out t0
L17:
L14:
# fim de função
halt

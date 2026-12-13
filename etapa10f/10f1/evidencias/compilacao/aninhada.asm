loadIM t61 155
jump main
id:
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
load t0 16
loadIM t1 1
add t3 t0 t1
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
par:
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[17]
load t0 0
store t0 17
# PARAM b reservado em mem[18]
load t0 1
store t0 18
load t0 17
loadIM t1 10
mult t4 t0 t1
move t0 t4
load t1 18
add t5 t0 t1
move t62 t5
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# arg0 = 4
loadIM t0 4
store t0 0
# arg1 = 9
loadIM t0 9
store t0 1
jal id
move t6 t62
# arg0 = t6
move t0 t6
store t0 0
jal par
move t7 t62
move t0 t7
out t0
# fim de função
halt

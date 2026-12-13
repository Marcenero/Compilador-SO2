# dados estaticos: ultimo=29 argumentos=0..15
loadIM t61 255
jump main
# GLOBAL_ARRAY linha reservado em mem[16..25]
pascal:
# reserva entrada pascal palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 30
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[26]
load t0 0
store t0 26
# LOCAL i reservado em mem[27]
# LOCAL j reservado em mem[28]
loadIM t0 0
store t0 27
_L0:
load t0 27
loadIM t1 10
blt t0 t1 _L1
jump _L2
_L1:
# %0[%2] = 0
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
jump _L0
_L2:
# %0[0] = 1
loadIM t0 16
loadIM t2 1
storeD t2 t0 0
loadIM t0 0
store t0 27
_L3:
load t0 27
load t1 26
blt t0 t1 _L4
jump _L5
_L4:
load t0 27
store t0 28
_L6:
load t0 28
loadIM t1 0
bgt t0 t1 _L7
jump _L8
_L7:
# $3 = %0[%3]
loadIM t0 16
load t1 28
add t1 t0 t1
loadI t3 t1
load t0 28
loadIM t1 1
sub t4 t0 t1
# $5 = %0[$4]
loadIM t0 16
move t1 t4
add t1 t0 t1
loadI t5 t1
move t0 t3
move t1 t5
add t4 t0 t1
# %0[%3] = $4
loadIM t0 16
move t2 t4
load t1 28
add t1 t0 t1
storeI t2 t1
load t0 28
loadIM t1 1
sub t3 t0 t1
move t0 t3
store t0 28
jump _L6
_L8:
loadIM t0 0
store t0 28
_L9:
load t0 28
load t1 27
ble t0 t1 _L10
jump _L11
_L10:
# $3 = %0[%3]
loadIM t0 16
load t1 28
add t1 t0 t1
loadI t3 t1
move t0 t3
out t0
load t0 28
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 28
jump _L9
_L11:
load t0 27
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 27
jump _L3
_L5:
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# LOCAL n reservado em mem[29]
in t3
move t0 t3
store t0 29
load t0 29
loadIM t1 0
beq t0 t1 _L12
jump _L13
_L12:
loadIM t0 8192
loadIM t1 8
mult t3 t0 t1
move t0 t3
loadIM t1 1
add t4 t0 t1
move t0 t4
out t0
jump _L14
_L13:
load t0 29
loadIM t1 10
ble t0 t1 _L15
jump _L16
_L15:
# reserva chamada main palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 30
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %4
load t0 29
store t0 0
load t0 29
storeI t0 t61
subi t61 t61 1
jal pascal
addi t61 t61 1
loadI t0 t61
store t0 29
jump _L17
_L16:
loadIM t0 8192
loadIM t1 8
mult t3 t0 t1
move t0 t3
loadIM t1 1
add t4 t0 t1
move t0 t4
out t0
_L17:
_L14:
loadIM t62 0
_so_exit_main:
syscall 4
# fim de função
_so_pilha_sem_espaco:
loadIM t62 8
multi t62 t62 8192
ori t62 t62 2
out t62
syscall 4

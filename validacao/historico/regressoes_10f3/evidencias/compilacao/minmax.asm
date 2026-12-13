# dados estaticos: ultimo=31 argumentos=0..15
loadIM t61 255
jump main
# GLOBAL_ARRAY vet reservado em mem[16..25]
minmax:
# reserva entrada minmax palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 32
blt t61 t0 _so_pilha_sem_espaco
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
# $3 = %1[0]
load t0 26
loadD t3 t0 0
move t0 t3
store t0 29
# $3 = %1[0]
load t0 26
loadD t3 t0 0
move t0 t3
store t0 30
loadIM t0 1
store t0 28
_L0:
load t0 28
load t1 27
blt t0 t1 _L1
jump _L2
_L1:
# $3 = %1[%3]
load t0 26
load t1 28
add t1 t0 t1
loadI t3 t1
move t0 t3
load t1 29
bge t0 t1 _L3
# $3 = %1[%3]
load t0 26
load t1 28
add t1 t0 t1
loadI t3 t1
move t0 t3
store t0 29
_L3:
# $3 = %1[%3]
load t0 26
load t1 28
add t1 t0 t1
loadI t3 t1
move t0 t3
load t1 30
ble t0 t1 _L4
# $3 = %1[%3]
load t0 26
load t1 28
add t1 t0 t1
loadI t3 t1
move t0 t3
store t0 30
_L4:
load t0 28
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 28
jump _L0
_L2:
load t0 29
out t0
load t0 30
out t0
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# LOCAL i reservado em mem[31]
loadIM t0 0
store t0 31
_L5:
load t0 31
loadIM t1 10
blt t0 t1 _L6
jump _L7
_L6:
in t3
# %0[%6] = $3
loadIM t0 16
move t2 t3
load t1 31
add t1 t0 t1
storeI t2 t1
load t0 31
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 31
jump _L5
_L7:
# reserva chamada main palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 32
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %0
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

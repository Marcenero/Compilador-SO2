# dados estaticos: ultimo=32 argumentos=0..15
loadIM t61 255
jump main
# GLOBAL_ARRAY vet reservado em mem[16..25]
busca:
# reserva entrada busca palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 33
blt t61 t0 _so_pilha_sem_espaco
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
_L0:
load t0 29
load t1 27
blt t0 t1 _L1
jump _L2
_L1:
# $3 = %1[%4]
load t0 26
load t1 29
add t1 t0 t1
loadI t3 t1
move t0 t3
load t1 28
bne t0 t1 _L3
load t62 29
addi t61 t61 1
loadI t63 t61
jumpR t63
_L3:
load t0 29
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 29
jump _L0
_L2:
loadIM t62 11
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# LOCAL i reservado em mem[30]
# LOCAL valor reservado em mem[31]
# LOCAL posicao reservado em mem[32]
loadIM t0 0
store t0 30
_L4:
load t0 30
loadIM t1 10
blt t0 t1 _L5
jump _L6
_L5:
in t3
# %0[%5] = $3
loadIM t0 16
move t2 t3
load t1 30
add t1 t0 t1
storeI t2 t1
load t0 30
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 30
jump _L4
_L6:
in t3
move t0 t3
store t0 31
# reserva chamada main palavras=3
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 35
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %0
loadIM t0 16
store t0 0
# arg1 = 10
loadIM t0 10
store t0 1
# arg2 = %6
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
move t3 t62
move t0 t3
store t0 32
load t0 32
out t0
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

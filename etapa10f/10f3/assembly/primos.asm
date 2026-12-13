# dados estaticos: ultimo=20 argumentos=0..15
loadIM t61 255
jump main
ehPrimo:
# reserva entrada ehPrimo palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 21
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
# LOCAL d reservado em mem[17]
load t0 16
loadIM t1 2
bge t0 t1 _L0
loadIM t62 0
addi t61 t61 1
loadI t63 t61
jumpR t63
_L0:
loadIM t0 2
store t0 17
_L1:
load t0 17
load t1 16
blt t0 t1 _L2
jump _L3
_L2:
load t0 16
load t1 17
rem t3 t0 t1
move t0 t3
loadIM t1 0
bne t0 t1 _L4
loadIM t62 0
addi t61 t61 1
loadI t63 t61
jumpR t63
_L4:
load t0 17
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 17
jump _L1
_L3:
loadIM t62 1
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# LOCAL n reservado em mem[18]
# LOCAL i reservado em mem[19]
# LOCAL quantidade reservado em mem[20]
in t3
move t0 t3
store t0 18
load t0 18
loadIM t1 128
ble t0 t1 _L5
jump _L6
_L5:
loadIM t0 2
store t0 19
loadIM t0 0
store t0 20
_L8:
load t0 19
load t1 18
ble t0 t1 _L9
jump _L10
_L9:
# reserva chamada main palavras=3
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 23
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %3
load t0 19
store t0 0
load t0 20
storeI t0 t61
subi t61 t61 1
load t0 19
storeI t0 t61
subi t61 t61 1
load t0 18
storeI t0 t61
subi t61 t61 1
jal ehPrimo
addi t61 t61 1
loadI t0 t61
store t0 18
addi t61 t61 1
loadI t0 t61
store t0 19
addi t61 t61 1
loadI t0 t61
store t0 20
move t3 t62
move t0 t3
loadIM t1 1
bne t0 t1 _L11
load t0 20
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 20
_L11:
load t0 19
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 19
jump _L8
_L10:
load t0 20
out t0
jump _L7
_L6:
loadIM t0 8192
loadIM t1 8
mult t3 t0 t1
move t0 t3
loadIM t1 1
add t4 t0 t1
move t0 t4
out t0
_L7:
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

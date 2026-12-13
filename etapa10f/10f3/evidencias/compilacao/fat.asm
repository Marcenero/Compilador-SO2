# dados estaticos: ultimo=18 argumentos=0..15
loadIM t61 255
jump main
fatorial:
# reserva entrada fatorial palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 19
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
load t0 16
loadIM t1 1
ble t0 t1 _L0
jump _L1
_L0:
loadIM t62 1
addi t61 t61 1
loadI t63 t61
jumpR t63
_L1:
load t0 16
loadIM t1 1
sub t3 t0 t1
# reserva chamada fatorial palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 19
blt t61 t0 _so_pilha_sem_espaco
# arg0 = $3
move t0 t3
store t0 0
load t0 16
storeI t0 t61
subi t61 t61 1
jal fatorial
addi t61 t61 1
loadI t0 t61
store t0 16
move t3 t62
load t0 16
move t1 t3
mult t4 t0 t1
move t62 t4
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# LOCAL n reservado em mem[17]
# LOCAL fat reservado em mem[18]
in t3
move t0 t3
store t0 17
load t0 17
loadIM t1 12
ble t0 t1 _L3
jump _L4
_L3:
# reserva chamada main palavras=2
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 20
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %1
load t0 17
store t0 0
load t0 18
storeI t0 t61
subi t61 t61 1
load t0 17
storeI t0 t61
subi t61 t61 1
jal fatorial
addi t61 t61 1
loadI t0 t61
store t0 17
addi t61 t61 1
loadI t0 t61
store t0 18
move t3 t62
move t0 t3
store t0 18
load t0 18
out t0
jump _L5
_L4:
loadIM t0 8192
loadIM t1 8
mult t3 t0 t1
move t0 t3
loadIM t1 1
add t4 t0 t1
move t0 t4
out t0
_L5:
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

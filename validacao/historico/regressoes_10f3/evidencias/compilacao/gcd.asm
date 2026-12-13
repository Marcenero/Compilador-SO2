# dados estaticos: ultimo=19 argumentos=0..15
loadIM t61 255
jump main
gcd:
# reserva entrada gcd palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 20
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM u reservado em mem[16]
load t0 0
store t0 16
# PARAM v reservado em mem[17]
load t0 1
store t0 17
load t0 17
loadIM t1 0
beq t0 t1 _L0
jump _L1
_L0:
load t62 16
addi t61 t61 1
loadI t63 t61
jumpR t63
_L1:
load t0 16
load t1 17
div t3 t0 t1
move t0 t3
load t1 17
mult t4 t0 t1
load t0 16
move t1 t4
sub t3 t0 t1
# reserva chamada gcd palavras=2
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 21
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %1
load t0 17
store t0 0
# arg1 = $3
move t0 t3
store t0 1
load t0 17
storeI t0 t61
subi t61 t61 1
load t0 16
storeI t0 t61
subi t61 t61 1
jal gcd
addi t61 t61 1
loadI t0 t61
store t0 16
addi t61 t61 1
loadI t0 t61
store t0 17
move t3 t62
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# LOCAL x reservado em mem[18]
# LOCAL y reservado em mem[19]
in t3
move t0 t3
store t0 18
in t3
move t0 t3
store t0 19
# reserva chamada main palavras=2
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 21
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %2
load t0 18
store t0 0
# arg1 = %3
load t0 19
store t0 1
load t0 19
storeI t0 t61
subi t61 t61 1
load t0 18
storeI t0 t61
subi t61 t61 1
jal gcd
addi t61 t61 1
loadI t0 t61
store t0 18
addi t61 t61 1
loadI t0 t61
store t0 19
move t3 t62
move t0 t3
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

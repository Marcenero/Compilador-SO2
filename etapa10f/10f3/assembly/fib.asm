# dados estaticos: ultimo=20 argumentos=0..15
loadIM t61 255
jump main
fib:
# reserva entrada fib palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 21
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
# LOCAL primeiro reservado em mem[17]
# LOCAL segundo reservado em mem[18]
load t0 16
loadIM t1 1
bgt t0 t1 _L0
load t62 16
addi t61 t61 1
loadI t63 t61
jumpR t63
_L0:
load t0 16
loadIM t1 1
sub t3 t0 t1
# reserva chamada fib palavras=3
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 23
blt t61 t0 _so_pilha_sem_espaco
# arg0 = $3
move t0 t3
store t0 0
load t0 18
storeI t0 t61
subi t61 t61 1
load t0 17
storeI t0 t61
subi t61 t61 1
load t0 16
storeI t0 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t0 t61
store t0 16
addi t61 t61 1
loadI t0 t61
store t0 17
addi t61 t61 1
loadI t0 t61
store t0 18
move t3 t62
move t0 t3
store t0 17
load t0 16
loadIM t1 2
sub t3 t0 t1
# reserva chamada fib palavras=3
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 23
blt t61 t0 _so_pilha_sem_espaco
# arg0 = $3
move t0 t3
store t0 0
load t0 18
storeI t0 t61
subi t61 t61 1
load t0 17
storeI t0 t61
subi t61 t61 1
load t0 16
storeI t0 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t0 t61
store t0 16
addi t61 t61 1
loadI t0 t61
store t0 17
addi t61 t61 1
loadI t0 t61
store t0 18
move t3 t62
move t0 t3
store t0 18
load t0 17
load t1 18
add t3 t0 t1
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
# LOCAL n reservado em mem[19]
# LOCAL resultado reservado em mem[20]
in t3
move t0 t3
store t0 19
load t0 19
loadIM t1 16
ble t0 t1 _L1
jump _L2
_L1:
# reserva chamada main palavras=2
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 22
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
jal fib
addi t61 t61 1
loadI t0 t61
store t0 19
addi t61 t61 1
loadI t0 t61
store t0 20
move t3 t62
move t0 t3
store t0 20
load t0 20
out t0
jump _L3
_L2:
loadIM t0 8192
loadIM t1 8
mult t3 t0 t1
move t0 t3
loadIM t1 1
add t4 t0 t1
move t0 t4
out t0
_L3:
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

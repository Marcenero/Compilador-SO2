# dados estaticos: ultimo=23 argumentos=0..15
loadIM t61 255
jump main
potencia:
# reserva entrada potencia palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 24
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM base reservado em mem[16]
load t0 0
store t0 16
# PARAM expoente reservado em mem[17]
load t0 1
store t0 17
# LOCAL resultado reservado em mem[18]
# LOCAL i reservado em mem[19]
# LOCAL limite reservado em mem[20]
loadIM t0 1
store t0 18
load t0 17
loadIM t1 0
ble t0 t1 _L0
load t0 16
loadIM t1 0
beq t0 t1 _L1
jump _L2
_L1:
loadIM t0 0
store t0 18
jump _L3
_L2:
load t0 16
loadIM t1 1
ble t0 t1 _L4
loadIM t0 8192
loadIM t1 8
mult t3 t0 t1
move t0 t3
store t0 20
load t0 20
loadIM t1 1
sub t3 t0 t1
load t0 20
loadIM t1 1
add t4 t0 t1
move t0 t3
move t1 t4
mult t5 t0 t1
move t0 t5
store t0 20
load t0 20
load t1 16
div t3 t0 t1
move t0 t3
store t0 20
loadIM t0 0
store t0 19
_L5:
load t0 19
load t1 17
blt t0 t1 _L6
jump _L7
_L6:
load t0 18
load t1 20
bgt t0 t1 _L8
jump _L9
_L8:
loadIM t0 8192
loadIM t1 8
mult t3 t0 t1
move t0 t3
loadIM t1 1
add t4 t0 t1
move t0 t4
store t0 18
load t0 17
store t0 19
jump _L10
_L9:
load t0 18
load t1 16
mult t3 t0 t1
move t0 t3
store t0 18
load t0 19
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 19
_L10:
jump _L5
_L7:
_L4:
_L3:
_L0:
load t62 18
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# LOCAL base reservado em mem[21]
# LOCAL expoente reservado em mem[22]
# LOCAL resultado reservado em mem[23]
in t3
move t0 t3
store t0 21
in t3
move t0 t3
store t0 22
# reserva chamada main palavras=3
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 26
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %5
load t0 21
store t0 0
# arg1 = %6
load t0 22
store t0 1
load t0 23
storeI t0 t61
subi t61 t61 1
load t0 22
storeI t0 t61
subi t61 t61 1
load t0 21
storeI t0 t61
subi t61 t61 1
jal potencia
addi t61 t61 1
loadI t0 t61
store t0 21
addi t61 t61 1
loadI t0 t61
store t0 22
addi t61 t61 1
loadI t0 t61
store t0 23
move t3 t62
move t0 t3
store t0 23
load t0 23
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

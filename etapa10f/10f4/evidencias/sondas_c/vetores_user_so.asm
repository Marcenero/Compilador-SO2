# dados estaticos: ultimo=20 argumentos=0..15
loadIM t61 255
jump main
guardar:
# reserva entrada guardar palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 21
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM_ARRAY a reservado em mem[16..16]
load t0 0
store t0 16
# PARAM v reservado em mem[17]
load t0 1
store t0 17
# %0[0] = %1
load t0 16
load t2 17
storeD t2 t0 0
# $3 = %0[0]
load t0 16
loadD t3 t0 0
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
rec:
# reserva entrada rec palavras=3
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 23
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
storeI t60 t61
subi t61 t61 1
subi t61 t61 1
addi t60 t61 1
# PARAM n reservado em mem[18]
load t0 0
store t0 18
# PARAM_ARRAY pai reservado em mem[19..19]
load t0 1
store t0 19
# LOCAL_ARRAY local em FP+0, 1 palavras
# LOCAL soma reservado em mem[20]
# %4[0] = %2
addi t0 t60 0
load t2 18
storeD t2 t0 0
load t0 18
loadIM t1 0
bne t0 t1 _L0
# %3[0] = 41
load t0 19
loadIM t2 41
storeD t2 t0 0
# $3 = %4[0]
addi t0 t60 0
loadD t3 t0 0
move t62 t3
addi t61 t61 1
addi t61 t61 1
loadI t60 t61
addi t61 t61 1
loadI t63 t61
jumpR t63
_L0:
load t0 18
loadIM t1 1
sub t3 t0 t1
# reserva chamada rec palavras=3
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 23
blt t61 t0 _so_pilha_sem_espaco
# arg0 = $3
move t0 t3
store t0 0
# arg1 = %4
addi t0 t60 0
store t0 1
load t0 20
storeI t0 t61
subi t61 t61 1
load t0 19
storeI t0 t61
subi t61 t61 1
load t0 18
storeI t0 t61
subi t61 t61 1
jal rec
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
store t0 20
# $3 = %4[0]
addi t0 t60 0
loadD t3 t0 0
move t0 t3
load t1 20
add t4 t0 t1
move t62 t4
addi t61 t61 1
addi t61 t61 1
loadI t60 t61
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
addi t61 t61 1
loadI t60 t61
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=2
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 22
blt t61 t0 _so_pilha_sem_espaco
storeI t60 t61
subi t61 t61 1
subi t61 t61 1
addi t60 t61 1
# LOCAL_ARRAY v em FP+0, 1 palavras
# %6[0] = 3
addi t0 t60 0
loadIM t2 3
storeD t2 t0 0
# reserva chamada main palavras=0
# arg0 = %6
addi t0 t60 0
store t0 0
# arg1 = 7
loadIM t0 7
store t0 1
jal guardar
move t3 t62
move t0 t3
out t0
# $3 = %6[0]
addi t0 t60 0
loadD t3 t0 0
move t0 t3
out t0
# reserva chamada main palavras=0
# arg0 = 3
loadIM t0 3
store t0 0
# arg1 = %6
addi t0 t60 0
store t0 1
jal rec
move t3 t62
move t0 t3
out t0
# $3 = %6[0]
addi t0 t60 0
loadD t3 t0 0
move t0 t3
out t0
loadIM t62 0
_so_exit_main:
addi t61 t61 1
addi t61 t61 1
loadI t60 t61
syscall 4
# fim de função
_so_pilha_sem_espaco:
loadIM t62 8
multi t62 t62 8192
ori t62 t62 2
out t62
syscall 4

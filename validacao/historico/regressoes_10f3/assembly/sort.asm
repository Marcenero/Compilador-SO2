# dados estaticos: ultimo=38 argumentos=0..15
loadIM t61 255
jump main
# GLOBAL_ARRAY vet reservado em mem[16..25]
minloc:
# reserva entrada minloc palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 39
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM_ARRAY a reservado em mem[26..26]
load t0 0
store t0 26
# PARAM low reservado em mem[27]
load t0 1
store t0 27
# PARAM high reservado em mem[28]
load t0 2
store t0 28
# LOCAL i reservado em mem[29]
# LOCAL x reservado em mem[30]
# LOCAL k reservado em mem[31]
load t0 27
store t0 31
# $3 = %1[%2]
load t0 26
load t1 27
add t1 t0 t1
loadI t3 t1
move t0 t3
store t0 30
load t0 27
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 29
_L0:
load t0 29
load t1 28
blt t0 t1 _L1
jump _L2
_L1:
# $3 = %1[%4]
load t0 26
load t1 29
add t1 t0 t1
loadI t3 t1
move t0 t3
load t1 30
bge t0 t1 _L3
# $3 = %1[%4]
load t0 26
load t1 29
add t1 t0 t1
loadI t3 t1
move t0 t3
store t0 30
load t0 29
store t0 31
_L3:
load t0 29
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 29
jump _L0
_L2:
load t62 31
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
sort:
# reserva entrada sort palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 39
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM_ARRAY a reservado em mem[32..32]
load t0 0
store t0 32
# PARAM low reservado em mem[33]
load t0 1
store t0 33
# PARAM high reservado em mem[34]
load t0 2
store t0 34
# LOCAL i reservado em mem[35]
# LOCAL k reservado em mem[36]
load t0 33
store t0 35
_L4:
load t0 34
loadIM t1 1
sub t3 t0 t1
load t0 35
move t1 t3
blt t0 t1 _L5
jump _L6
_L5:
# LOCAL t reservado em mem[37]
# reserva chamada sort palavras=6
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 44
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %7
load t0 32
store t0 0
# arg1 = %10
load t0 35
store t0 1
# arg2 = %9
load t0 34
store t0 2
load t0 37
storeI t0 t61
subi t61 t61 1
load t0 36
storeI t0 t61
subi t61 t61 1
load t0 35
storeI t0 t61
subi t61 t61 1
load t0 34
storeI t0 t61
subi t61 t61 1
load t0 33
storeI t0 t61
subi t61 t61 1
load t0 32
storeI t0 t61
subi t61 t61 1
jal minloc
addi t61 t61 1
loadI t0 t61
store t0 32
addi t61 t61 1
loadI t0 t61
store t0 33
addi t61 t61 1
loadI t0 t61
store t0 34
addi t61 t61 1
loadI t0 t61
store t0 35
addi t61 t61 1
loadI t0 t61
store t0 36
addi t61 t61 1
loadI t0 t61
store t0 37
move t3 t62
move t0 t3
store t0 36
# $3 = %7[%11]
load t0 32
load t1 36
add t1 t0 t1
loadI t3 t1
move t0 t3
store t0 37
# $3 = %7[%10]
load t0 32
load t1 35
add t1 t0 t1
loadI t3 t1
# %7[%11] = $3
load t0 32
move t2 t3
load t1 36
add t1 t0 t1
storeI t2 t1
# %7[%10] = %12
load t0 32
load t2 37
load t1 35
add t1 t0 t1
storeI t2 t1
load t0 35
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 35
jump _L4
_L6:
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# LOCAL i reservado em mem[38]
loadIM t0 0
store t0 38
_L7:
load t0 38
loadIM t1 10
blt t0 t1 _L8
jump _L9
_L8:
in t3
# %0[%13] = $3
loadIM t0 16
move t2 t3
load t1 38
add t1 t0 t1
storeI t2 t1
load t0 38
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 38
jump _L7
_L9:
# reserva chamada main palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 39
blt t61 t0 _so_pilha_sem_espaco
# arg0 = %0
loadIM t0 16
store t0 0
# arg1 = 0
loadIM t0 0
store t0 1
# arg2 = 10
loadIM t0 10
store t0 2
load t0 38
storeI t0 t61
subi t61 t61 1
jal sort
addi t61 t61 1
loadI t0 t61
store t0 38
loadIM t0 0
store t0 38
_L10:
load t0 38
loadIM t1 10
blt t0 t1 _L11
jump _L12
_L11:
# $3 = %0[%13]
loadIM t0 16
load t1 38
add t1 t0 t1
loadI t3 t1
move t0 t3
out t0
load t0 38
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 38
jump _L10
_L12:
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

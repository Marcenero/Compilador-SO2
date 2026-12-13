# dados estaticos: ultimo=39 argumentos=0..15
# Prefixo da RAM de instruções do kernel.
_vetor_boot:
jump _kernel_boot
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
_vetor_retomada:
jump _kernel_retomada
nop
nop
nop
nop
nop
nop
nop
_vetor_irq:
loadIM t3 77
_vetor_eret:
eret

_kernel_boot:
loadIM t61 255
loadIM t60 0
jump main

_kernel_retomada:
loadIM t61 255
loadIM t60 0
jal retomar
jump main

# início do código C-
# GLOBAL mascara reservado em mem[16]
# GLOBAL_ARRAY ids reservado em mem[17..26]
quantidade:
# reserva entrada quantidade palavras=1
loadIM t0 255
bgt t61 t0 _kernel_pilha_sem_espaco
loadIM t0 40
blt t61 t0 _kernel_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# LOCAL valor reservado em mem[27]
_L0:
loadIM t0 1
loadIM t1 0
bne t0 t1 _L1
jump _L2
_L1:
loadIM t0 0
config_fase t0 1
in t3
move t0 t3
store t0 27
load t0 27
loadIM t1 1
blt t0 t1 _L3
load t0 27
loadIM t1 10
bgt t0 t1 _L4
load t62 27
addi t61 t61 1
loadI t63 t61
jumpR t63
_L4:
_L3:
loadIM t0 0
config_fase t0 3
in t0
jump _L0
_L2:
loadIM t62 0
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
selecionar:
# reserva entrada selecionar palavras=1
loadIM t0 255
bgt t61 t0 _kernel_pilha_sem_espaco
loadIM t0 40
blt t61 t0 _kernel_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM total reservado em mem[28]
load t0 0
store t0 28
# LOCAL pid reservado em mem[29]
# LOCAL id reservado em mem[30]
# LOCAL bit reservado em mem[31]
loadIM t0 0
store t0 16
loadIM t0 0
store t0 29
loadIM t0 1
store t0 31
_L5:
load t0 29
load t1 28
blt t0 t1 _L6
jump _L7
_L6:
load t0 29
config_fase t0 2
in t3
move t0 t3
store t0 30
load t0 30
loadIM t1 1
blt t0 t1 _L8
jump _L9
_L8:
loadIM t0 0
config_fase t0 3
in t0
jump _L10
_L9:
load t0 30
loadIM t1 10
bgt t0 t1 _L11
jump _L12
_L11:
loadIM t0 0
config_fase t0 3
in t0
jump _L13
_L12:
# %1[%4] = %5
loadIM t0 17
load t2 30
load t1 29
add t1 t0 t1
storeI t2 t1
loadIM t0 16
load t1 29
mult t3 t0 t1
move t0 t3
load t1 30
add t4 t0 t1
move t0 t4
config_preparar t0
load t0 16
load t1 31
add t3 t0 t1
move t0 t3
store t0 16
load t0 31
loadIM t1 2
mult t3 t0 t1
move t0 t3
store t0 31
load t0 29
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 29
_L13:
_L10:
jump _L5
_L7:
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
apresentar:
# reserva entrada apresentar palavras=1
loadIM t0 255
bgt t61 t0 _kernel_pilha_sem_espaco
loadIM t0 40
blt t61 t0 _kernel_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# PARAM pid reservado em mem[32]
load t0 0
store t0 32
# LOCAL meta reservado em mem[33]
# LOCAL contagem reservado em mem[34]
# LOCAL dados reservado em mem[35]
# LOCAL indice reservado em mem[36]
# LOCAL endereco reservado em mem[37]
loadIM t0 896
load t1 32
add t3 t0 t1
move t0 t3
loadI t3 t0
move t0 t3
store t0 33
load t0 33
loadIM t1 128
rem t3 t0 t1
move t0 t3
store t0 34
# $3 = %1[%7]
loadIM t0 17
load t1 32
add t1 t0 t1
loadI t3 t1
loadIM t0 16
move t1 t3
mult t4 t0 t1
move t0 t4
load t1 32
add t3 t0 t1
move t0 t3
store t0 35
load t0 34
loadIM t1 0
beq t0 t1 _L14
jump _L15
_L14:
load t0 35
config_fase t0 6
in t0
jump _L16
_L15:
load t0 33
loadIM t1 128
blt t0 t1 _L17
load t0 35
config_fase t0 7
in t0
_L17:
loadIM t0 256
load t1 34
mult t3 t0 t1
load t0 35
move t1 t3
add t4 t0 t1
move t0 t4
store t0 35
loadIM t0 0
store t0 36
loadIM t0 64
load t1 32
mult t3 t0 t1
loadIM t0 256
move t1 t3
add t4 t0 t1
move t0 t4
store t0 37
_L18:
load t0 36
load t1 34
blt t0 t1 _L19
jump _L20
_L19:
loadIM t0 4
multi t0 t0 8192
load t1 36
mult t3 t0 t1
load t0 35
move t1 t3
add t4 t0 t1
move t0 t4
config_fase t0 5
load t0 37
loadI t3 t0
move t0 t3
out t0
load t0 36
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 36
load t0 37
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 37
jump _L18
_L20:
_L16:
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
retomar:
# reserva entrada retomar palavras=1
loadIM t0 255
bgt t61 t0 _kernel_pilha_sem_espaco
loadIM t0 40
blt t61 t0 _kernel_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# LOCAL restantes reservado em mem[38]
# LOCAL pid reservado em mem[39]
load t0 16
store t0 38
loadIM t0 0
store t0 39
_L21:
load t0 38
loadIM t1 0
bne t0 t1 _L22
jump _L23
_L22:
load t0 38
loadIM t1 2
rem t3 t0 t1
move t0 t3
loadIM t1 1
bne t0 t1 _L24
# reserva chamada retomar palavras=2
loadIM t0 255
bgt t61 t0 _kernel_pilha_sem_espaco
loadIM t0 41
blt t61 t0 _kernel_pilha_sem_espaco
# arg0 = %14
load t0 39
store t0 0
load t0 39
storeI t0 t61
subi t61 t61 1
load t0 38
storeI t0 t61
subi t61 t61 1
jal apresentar
addi t61 t61 1
loadI t0 t61
store t0 38
addi t61 t61 1
loadI t0 t61
store t0 39
_L24:
load t0 38
loadIM t1 2
div t3 t0 t1
move t0 t3
store t0 38
load t0 39
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 39
jump _L21
_L23:
loadIM t0 0
config_fase t0 8
in t0
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
loadIM t0 0
config_fase t0 1
in t0
loadIM t0 162
config_preparar t0
loadIM t0 27
config_preparar t0
loadIM t0 274
config_preparar t0
loadIM t0 18
config_preparar t0
loadIM t0 147
config_preparar t0
loadIM t0 0
config_publicar t0
loadIM t0 770
config_publicar t0
loadIM t0 514
store t0 16
# %1[1] = 2
loadIM t0 17
loadIM t2 2
storeD t2 t0 1
# %1[9] = 3
loadIM t0 17
loadIM t2 3
storeD t2 t0 9
loadIM t0 0
config_fase t0 4
load t0 16
config_publicar t0
iniciar_usuario 0
_kernel_fim:
halt
# fim de função
_kernel_pilha_sem_espaco:
loadIM t62 8
multi t62 t62 8192
ori t62 t62 2
out t62
halt

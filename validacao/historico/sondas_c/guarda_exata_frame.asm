# dados estaticos: ultimo=254 argumentos=0..15
loadIM t61 255
jump main
# GLOBAL_ARRAY canario reservado em mem[16..254]
ler:
# reserva entrada ler palavras=1
loadIM t0 255
bgt t61 t0 _so_pilha_sem_espaco
loadIM t0 255
blt t61 t0 _so_pilha_sem_espaco
storeI t63 t61
subi t61 t61 1
# $3 = %0[238]
loadIM t0 16
loadD t3 t0 238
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
# %0[238] = 77
loadIM t0 16
loadIM t2 77
storeD t2 t0 238
# reserva chamada main palavras=0
jal ler
move t3 t62
move t0 t3
out t0
loadIM t62 5
jump _so_exit_main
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

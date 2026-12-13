# dados estaticos: ultimo=17 argumentos=0..15
loadIM t61 155
jump main
# GLOBAL t3 reservado em mem[16]
constante:
# reserva entrada constante palavras=1
storeI t63 t61
subi t61 t61 1
loadIM t0 9
store t0 16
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
loadIM t0 3
store t0 16
# LOCAL t3 reservado em mem[17]
loadIM t0 7
store t0 17
# reserva chamada main palavras=1
load t0 17
storeI t0 t61
subi t61 t61 1
jal constante
addi t61 t61 1
loadI t0 t61
store t0 17
move t3 t62
load t0 17
move t1 t3
add t4 t0 t1
move t0 t4
out t0
load t0 17
out t0
load t0 16
out t0
_so_exit_main:
halt
# fim de função

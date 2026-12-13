# dados estaticos: ultimo=18 argumentos=0..15
loadIM t61 155
jump main
id:
# reserva entrada id palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
load t0 16
loadIM t1 1
add t3 t0 t1
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
par:
# reserva entrada par palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[17]
load t0 0
store t0 17
# PARAM b reservado em mem[18]
load t0 1
store t0 18
load t0 17
loadIM t1 10
mult t3 t0 t1
move t0 t3
load t1 18
add t4 t0 t1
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
# reserva chamada main palavras=0
# arg0 = 9
loadIM t0 9
store t0 0
jal id
move t3 t62
# reserva chamada main palavras=0
# arg0 = 4
loadIM t0 4
store t0 0
# arg1 = $3
move t0 t3
store t0 1
jal par
move t3 t62
move t0 t3
out t0
_so_exit_main:
halt
# fim de função

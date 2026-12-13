# dados estaticos: ultimo=20 argumentos=0..15
loadIM t61 155
jump main
# GLOBAL g reservado em mem[16]
muda:
# reserva entrada muda palavras=1
storeI t63 t61
subi t61 t61 1
loadIM t0 9
store t0 16
loadIM t62 2
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
tripla:
# reserva entrada tripla palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[17]
load t0 0
store t0 17
# PARAM b reservado em mem[18]
load t0 1
store t0 18
# PARAM c reservado em mem[19]
load t0 2
store t0 19
load t0 17
loadIM t1 100
mult t3 t0 t1
load t0 18
loadIM t1 10
mult t4 t0 t1
move t0 t3
move t1 t4
add t5 t0 t1
move t0 t5
load t1 19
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
# LOCAL t3 reservado em mem[20]
loadIM t0 5
store t0 16
load t3 16
# reserva chamada main palavras=2
load t0 20
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal muda
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 20
move t4 t62
# reserva chamada main palavras=3
# arg0 = 0
loadIM t0 0
store t0 0
# arg1 = 0
loadIM t0 0
store t0 1
# arg2 = %0
load t0 16
store t0 2
load t0 20
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
storeI t4 t61
subi t61 t61 1
jal tripla
addi t61 t61 1
loadI t4 t61
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 20
move t5 t62
# reserva chamada main palavras=1
# arg0 = $3
move t0 t3
store t0 0
# arg1 = $4
move t0 t4
store t0 1
# arg2 = $5
move t0 t5
store t0 2
load t0 20
storeI t0 t61
subi t61 t61 1
jal tripla
addi t61 t61 1
loadI t0 t61
store t0 20
move t3 t62
move t0 t3
out t0
load t0 16
out t0
loadIM t0 4
store t0 16
load t3 16
# reserva chamada main palavras=2
load t0 20
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal muda
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 20
move t4 t62
move t0 t3
move t1 t4
add t5 t0 t1
move t0 t5
store t0 20
load t0 20
out t0
load t0 16
out t0
_so_exit_main:
halt
# fim de função

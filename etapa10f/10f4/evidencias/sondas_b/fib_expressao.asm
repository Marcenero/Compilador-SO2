# dados estaticos: ultimo=16 argumentos=0..15
loadIM t61 155
jump main
fib:
# reserva entrada fib palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM n reservado em mem[16]
load t0 0
store t0 16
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
# reserva chamada fib palavras=1
# arg0 = $3
move t0 t3
store t0 0
load t0 16
storeI t0 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t0 t61
store t0 16
move t3 t62
load t0 16
loadIM t1 2
sub t4 t0 t1
# reserva chamada fib palavras=2
# arg0 = $4
move t0 t4
store t0 0
load t0 16
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal fib
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 16
move t4 t62
move t0 t3
move t1 t4
add t5 t0 t1
move t62 t5
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
in t3
# reserva chamada main palavras=0
# arg0 = $3
move t0 t3
store t0 0
jal fib
move t3 t62
move t0 t3
out t0
_so_exit_main:
halt
# fim de função

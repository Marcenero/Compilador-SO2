# dados estaticos: ultimo=18 argumentos=0..15
loadIM t61 155
jump main
menorIgual:
# reserva entrada menorIgual palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[16]
load t0 0
store t0 16
# PARAM b reservado em mem[17]
load t0 1
store t0 17
load t0 16
load t1 17
ble t0 t1 _L0
loadIM t3 0
jump _L1
_L0:
loadIM t3 1
_L1:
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
# LOCAL x reservado em mem[18]
loadIM t0 2
loadIM t1 3
blt t0 t1 _L2
loadIM t3 0
jump _L3
_L2:
loadIM t3 1
_L3:
move t0 t3
store t0 18
load t0 18
out t0
loadIM t0 2
loadIM t1 3
beq t0 t1 _L4
loadIM t3 0
jump _L5
_L4:
loadIM t3 1
_L5:
move t0 t3
out t0
loadIM t0 2
loadIM t1 3
bne t0 t1 _L6
loadIM t3 0
jump _L7
_L6:
loadIM t3 1
_L7:
move t0 t3
out t0
loadIM t0 3
loadIM t1 2
bgt t0 t1 _L8
loadIM t3 0
jump _L9
_L8:
loadIM t3 1
_L9:
move t0 t3
out t0
loadIM t0 32
multi t0 t0 8192
multi t0 t0 8192
loadIM t1 31
multi t1 t1 8192
ori t1 t1 8191
multi t1 t1 8192
ori t1 t1 8191
bge t0 t1 _L10
loadIM t3 0
jump _L11
_L10:
loadIM t3 1
_L11:
move t0 t3
out t0
# reserva chamada main palavras=1
# arg0 = 7
loadIM t0 7
store t0 0
# arg1 = 7
loadIM t0 7
store t0 1
load t0 18
storeI t0 t61
subi t61 t61 1
jal menorIgual
addi t61 t61 1
loadI t0 t61
store t0 18
move t3 t62
move t0 t3
out t0
loadIM t0 3
loadIM t1 2
ble t0 t1 _L12
loadIM t3 0
jump _L13
_L12:
loadIM t3 1
_L13:
move t0 t3
out t0
loadIM t0 32
multi t0 t0 8192
multi t0 t0 8192
loadIM t1 1
bgt t0 t1 _L14
jump _L15
_L14:
loadIM t0 8
out t0
jump _L16
_L15:
loadIM t0 9
out t0
_L16:
loadIM t0 3
loadIM t1 3
bne t0 t1 _L17
loadIM t0 10
out t0
_L17:
_so_exit_main:
halt
# fim de função

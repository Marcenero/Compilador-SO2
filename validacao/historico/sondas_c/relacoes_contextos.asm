# dados estaticos: ultimo=32 argumentos=0..15
loadIM t61 155
jump main
id:
# reserva entrada id palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM x reservado em mem[16]
load t0 0
store t0 16
load t62 16
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
eq:
# reserva entrada eq palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[17]
load t0 0
store t0 17
# PARAM b reservado em mem[18]
load t0 1
store t0 18
load t0 17
load t1 18
beq t0 t1 _L0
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
ne:
# reserva entrada ne palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[19]
load t0 0
store t0 19
# PARAM b reservado em mem[20]
load t0 1
store t0 20
load t0 19
load t1 20
bne t0 t1 _L2
loadIM t3 0
jump _L3
_L2:
loadIM t3 1
_L3:
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
lt:
# reserva entrada lt palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[21]
load t0 0
store t0 21
# PARAM b reservado em mem[22]
load t0 1
store t0 22
load t0 21
load t1 22
blt t0 t1 _L4
loadIM t3 0
jump _L5
_L4:
loadIM t3 1
_L5:
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
le:
# reserva entrada le palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[23]
load t0 0
store t0 23
# PARAM b reservado em mem[24]
load t0 1
store t0 24
load t0 23
load t1 24
ble t0 t1 _L6
loadIM t3 0
jump _L7
_L6:
loadIM t3 1
_L7:
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
gt:
# reserva entrada gt palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[25]
load t0 0
store t0 25
# PARAM b reservado em mem[26]
load t0 1
store t0 26
load t0 25
load t1 26
bgt t0 t1 _L8
loadIM t3 0
jump _L9
_L8:
loadIM t3 1
_L9:
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
ge:
# reserva entrada ge palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[27]
load t0 0
store t0 27
# PARAM b reservado em mem[28]
load t0 1
store t0 28
load t0 27
load t1 28
bge t0 t1 _L10
loadIM t3 0
jump _L11
_L10:
loadIM t3 1
_L11:
move t62 t3
addi t61 t61 1
loadI t63 t61
jumpR t63
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
verificar:
# reserva entrada verificar palavras=1
storeI t63 t61
subi t61 t61 1
# PARAM a reservado em mem[29]
load t0 0
store t0 29
# PARAM b reservado em mem[30]
load t0 1
store t0 30
# LOCAL x reservado em mem[31]
# LOCAL mascara reservado em mem[32]
loadIM t0 0
store t0 32
load t0 29
load t1 30
bne t0 t1 _L12
load t0 32
loadIM t1 1
add t3 t0 t1
move t0 t3
store t0 32
_L12:
load t0 29
load t1 30
beq t0 t1 _L13
load t0 32
loadIM t1 2
add t3 t0 t1
move t0 t3
store t0 32
_L13:
load t0 29
load t1 30
bge t0 t1 _L14
load t0 32
loadIM t1 4
add t3 t0 t1
move t0 t3
store t0 32
_L14:
load t0 29
load t1 30
bgt t0 t1 _L15
load t0 32
loadIM t1 8
add t3 t0 t1
move t0 t3
store t0 32
_L15:
load t0 29
load t1 30
ble t0 t1 _L16
load t0 32
loadIM t1 16
add t3 t0 t1
move t0 t3
store t0 32
_L16:
load t0 29
load t1 30
blt t0 t1 _L17
load t0 32
loadIM t1 32
add t3 t0 t1
move t0 t3
store t0 32
_L17:
load t0 32
out t0
load t0 29
load t1 30
beq t0 t1 _L18
loadIM t3 0
jump _L19
_L18:
loadIM t3 1
_L19:
move t0 t3
store t0 31
load t0 31
store t0 32
load t0 29
load t1 30
bne t0 t1 _L20
loadIM t3 0
jump _L21
_L20:
loadIM t3 1
_L21:
move t0 t3
store t0 31
loadIM t0 2
load t1 31
mult t3 t0 t1
load t0 32
move t1 t3
add t4 t0 t1
move t0 t4
store t0 32
load t0 29
load t1 30
blt t0 t1 _L22
loadIM t3 0
jump _L23
_L22:
loadIM t3 1
_L23:
move t0 t3
store t0 31
loadIM t0 4
load t1 31
mult t3 t0 t1
load t0 32
move t1 t3
add t4 t0 t1
move t0 t4
store t0 32
load t0 29
load t1 30
ble t0 t1 _L24
loadIM t3 0
jump _L25
_L24:
loadIM t3 1
_L25:
move t0 t3
store t0 31
loadIM t0 8
load t1 31
mult t3 t0 t1
load t0 32
move t1 t3
add t4 t0 t1
move t0 t4
store t0 32
load t0 29
load t1 30
bgt t0 t1 _L26
loadIM t3 0
jump _L27
_L26:
loadIM t3 1
_L27:
move t0 t3
store t0 31
loadIM t0 16
load t1 31
mult t3 t0 t1
load t0 32
move t1 t3
add t4 t0 t1
move t0 t4
store t0 32
load t0 29
load t1 30
bge t0 t1 _L28
loadIM t3 0
jump _L29
_L28:
loadIM t3 1
_L29:
move t0 t3
store t0 31
loadIM t0 32
load t1 31
mult t3 t0 t1
load t0 32
move t1 t3
add t4 t0 t1
move t0 t4
store t0 32
load t0 32
out t0
load t0 29
load t1 30
beq t0 t1 _L30
loadIM t3 0
jump _L31
_L30:
loadIM t3 1
_L31:
# reserva chamada verificar palavras=4
# arg0 = $3
move t0 t3
store t0 0
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
jal id
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t3 t62
load t0 29
load t1 30
bne t0 t1 _L32
loadIM t4 0
jump _L33
_L32:
loadIM t4 1
_L33:
# reserva chamada verificar palavras=5
# arg0 = $4
move t0 t4
store t0 0
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal id
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t4 t62
loadIM t0 2
move t1 t4
mult t5 t0 t1
move t0 t3
move t1 t5
add t4 t0 t1
load t0 29
load t1 30
blt t0 t1 _L34
loadIM t3 0
jump _L35
_L34:
loadIM t3 1
_L35:
# reserva chamada verificar palavras=5
# arg0 = $3
move t0 t3
store t0 0
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t4 t61
subi t61 t61 1
jal id
addi t61 t61 1
loadI t4 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t3 t62
loadIM t0 4
move t1 t3
mult t5 t0 t1
move t0 t4
move t1 t5
add t3 t0 t1
load t0 29
load t1 30
ble t0 t1 _L36
loadIM t4 0
jump _L37
_L36:
loadIM t4 1
_L37:
# reserva chamada verificar palavras=5
# arg0 = $4
move t0 t4
store t0 0
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal id
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t4 t62
loadIM t0 8
move t1 t4
mult t5 t0 t1
move t0 t3
move t1 t5
add t4 t0 t1
load t0 29
load t1 30
bgt t0 t1 _L38
loadIM t3 0
jump _L39
_L38:
loadIM t3 1
_L39:
# reserva chamada verificar palavras=5
# arg0 = $3
move t0 t3
store t0 0
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t4 t61
subi t61 t61 1
jal id
addi t61 t61 1
loadI t4 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t3 t62
loadIM t0 16
move t1 t3
mult t5 t0 t1
move t0 t4
move t1 t5
add t3 t0 t1
load t0 29
load t1 30
bge t0 t1 _L40
loadIM t4 0
jump _L41
_L40:
loadIM t4 1
_L41:
# reserva chamada verificar palavras=5
# arg0 = $4
move t0 t4
store t0 0
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal id
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t4 t62
loadIM t0 32
move t1 t4
mult t5 t0 t1
move t0 t3
move t1 t5
add t4 t0 t1
move t0 t4
out t0
# reserva chamada verificar palavras=4
# arg0 = %13
load t0 29
store t0 0
# arg1 = %14
load t0 30
store t0 1
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
jal eq
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t3 t62
# reserva chamada verificar palavras=5
# arg0 = %13
load t0 29
store t0 0
# arg1 = %14
load t0 30
store t0 1
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal ne
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t4 t62
loadIM t0 2
move t1 t4
mult t5 t0 t1
move t0 t3
move t1 t5
add t4 t0 t1
# reserva chamada verificar palavras=5
# arg0 = %13
load t0 29
store t0 0
# arg1 = %14
load t0 30
store t0 1
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t4 t61
subi t61 t61 1
jal lt
addi t61 t61 1
loadI t4 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t3 t62
loadIM t0 4
move t1 t3
mult t5 t0 t1
move t0 t4
move t1 t5
add t3 t0 t1
# reserva chamada verificar palavras=5
# arg0 = %13
load t0 29
store t0 0
# arg1 = %14
load t0 30
store t0 1
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal le
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t4 t62
loadIM t0 8
move t1 t4
mult t5 t0 t1
move t0 t3
move t1 t5
add t4 t0 t1
# reserva chamada verificar palavras=5
# arg0 = %13
load t0 29
store t0 0
# arg1 = %14
load t0 30
store t0 1
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t4 t61
subi t61 t61 1
jal gt
addi t61 t61 1
loadI t4 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t3 t62
loadIM t0 16
move t1 t3
mult t5 t0 t1
move t0 t4
move t1 t5
add t3 t0 t1
# reserva chamada verificar palavras=5
# arg0 = %13
load t0 29
store t0 0
# arg1 = %14
load t0 30
store t0 1
load t0 32
storeI t0 t61
subi t61 t61 1
load t0 31
storeI t0 t61
subi t61 t61 1
load t0 30
storeI t0 t61
subi t61 t61 1
load t0 29
storeI t0 t61
subi t61 t61 1
storeI t3 t61
subi t61 t61 1
jal ge
addi t61 t61 1
loadI t3 t61
addi t61 t61 1
loadI t0 t61
store t0 29
addi t61 t61 1
loadI t0 t61
store t0 30
addi t61 t61 1
loadI t0 t61
store t0 31
addi t61 t61 1
loadI t0 t61
store t0 32
move t4 t62
loadIM t0 32
move t1 t4
mult t5 t0 t1
move t0 t3
move t1 t5
add t4 t0 t1
move t0 t4
out t0
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
main:
# reserva entrada main palavras=0
# reserva chamada main palavras=0
# arg0 = 7
loadIM t0 7
store t0 0
# arg1 = 7
loadIM t0 7
store t0 1
jal verificar
# reserva chamada main palavras=0
# arg0 = 1
loadIM t0 1
store t0 0
# arg1 = 2147483648
loadIM t0 32
multi t0 t0 8192
multi t0 t0 8192
store t0 1
jal verificar
# reserva chamada main palavras=0
# arg0 = 2147483648
loadIM t0 32
multi t0 t0 8192
multi t0 t0 8192
store t0 0
# arg1 = 1
loadIM t0 1
store t0 1
jal verificar
_so_exit_main:
halt
# fim de função

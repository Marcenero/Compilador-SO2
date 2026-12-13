loadIM t61 155
jump main
main:
# LOCAL resultado reservado em mem[16]
loadIM t0 5
store t0 16
_so_exit_main:
syscall 4
# fim de função
depois:
storeI t63 t61
subi t61 t61 1
loadIM t62 9
addi t61 t61 1
loadI t63 t61
jumpR t63
# fim de função
halt

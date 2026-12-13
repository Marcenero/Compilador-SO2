loadIM t61 155
jump main
main:
# LOCAL resultado reservado em mem[16]
loadIM t0 7
loadIM t1 5
add t3 t0 t1
move t0 t3
store t0 16
_so_exit_main:
syscall 4
# fim de função
halt

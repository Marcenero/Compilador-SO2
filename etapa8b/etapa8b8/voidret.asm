loadIM t61 155
jump main
main:
jump _so_exit_main
_so_exit_main:
syscall 4
# fim de função
halt

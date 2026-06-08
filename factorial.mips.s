# factorial in MIPS assembly.
# There is no `return` keyword anywhere. `return` is the line `jr $ra`.
# Watch the stack: every nested call must SAVE $ra (and $a0) before
# calling deeper, because one $ra register only remembers one caller.

.text                      # put the following in the text (code) segment
.globl main                # export `main` symbol so SPIM can start here

main:
    # --- set up the argument and call factorial ---
    li   $a0, 5             # $a0 = 5 (first argument register)
    jal  factorial           # jump to factorial; also set $ra to "what to do next" (return addr)

    # --- print the result ---
    move $a0, $v0           # move result into $a0 (syscall arg register)
    li   $v0, 1             # $v0 = 1 (syscall: print_int)
    syscall                 # do the syscall

    # --- print a newline ---
    li   $a0, 10            # $a0 = '\n' (ASCII 10)
    li   $v0, 11            # $v0 = 11 (syscall: print_char)
    syscall                 # do the syscall

    # --- exit cleanly ---
    li   $v0, 10            # $v0 = 10 (syscall: exit)
    syscall                 # do the syscall

factorial:
    addi $sp, $sp, -8       # allocate 8 bytes on the stack (grow stack frame)
    sw   $ra, 4($sp)        # save $ra: nested calls would overwrite it
    sw   $a0, 0($sp)        # save $a0: we'll need original N after recursion

    li   $t0, 1             # $t0 = 1 (temporary register)
    ble  $a0, $t0, base_case # if (N <= 1) goto base_case

    addi $a0, $a0, -1       # N = N - 1 (prepare recursive argument)
    jal  factorial           # recurse: factorial(N-1); result comes back in $v0
    lw   $a0, 0($sp)        # restore original N from stack
    mul  $v0, $v0, $a0      # $v0 = factorial(N-1) * N
    lw   $ra, 4($sp)        # restore saved $ra (teardown)
    addi $sp, $sp, 8        # free stack frame (shrink stack)
    jr   $ra                # jump to the continuation (return to caller)

base_case:
    li   $v0, 1             # base case value: factorial(0|1) = 1
    lw   $ra, 4($sp)        # restore saved $ra (teardown)
    addi $sp, $sp, 8        # free stack frame
    jr   $ra                # THIS is `return`: jump to $ra (the continuation)

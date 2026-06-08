// `return` is a jump that remembers where it came from.
//
// MIPS has no `return`. It has two cooperating jumps:
//   jal  label   "jump and link": jump to the subroutine AND stash the
//                address of the NEXT instruction into $ra (return-addr reg).
//   jr   $ra     "jump register": jump back to whatever $ra holds.
// So:  `return`  IS  `jr $ra`.
//
// One $ra only remembers ONE return point. Nested calls need a STACK:
// push $ra before calling deeper, pop it on the way out. That call stack
// is the runtime's keeping track of "where am I and how did I get here".

const stack = [] // the call stack: each frame remembers a return address + locals

const trace = (msg) => console.log(`${'  '.repeat(stack.length)}${msg}`)

function factorial (n, ra) {
  // Entering: a frame for THIS call is conceptually pushed.
  stack.push({ ra, n })
  trace(`jal factorial(n=${n})   -> push $ra=${JSON.stringify(ra)}, stack depth=${stack.length}`)

  const result = n <= 1
    ? 1
    : n * factorial(n - 1, `resume n=${n}`)

  // Returning: pop our frame and "jr $ra".
  const frame = stack.pop()
  trace(`jr $ra -> ${JSON.stringify(frame.ra)}   (return ${result}), stack depth=${stack.length}`)
  return result
}

console.log('=== computing factorial(4) on a modeled stack ===')
const answer = factorial(4, 'main')
console.log('answer =', answer)

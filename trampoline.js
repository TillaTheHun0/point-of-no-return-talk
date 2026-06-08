// The call stack is a FINITE resource. Each un-returned call holds a
// frame -- its saved $ra, args, locals. Recurse deep enough without
// returning and you exhaust the space the runtime gives you: overflow.
//
// Some language, and even JS runtimes (WebKit) optimize a call in tail position
// REUSES the frame instead of pushing one.

// JS engines (V8) do NOT do this, and so exceed the max callstack depth
// by leveraging a "trampoline", we can prevent exceeding the max call stack size

// --- 1. Naive deep recursion: each call waits on the next -> overflow. ---
function sumTo (n, acc = 0) {
  if (n === 0) return acc
  return sumTo(n - 1, acc + n) // tail position... but JS still pushes a frame
}

let blewUp = false
try {
  sumTo(100_000) // a million pending frames
} catch (err) {
  console.log('1. naive recursion:', err.constructor.name, err.message) // RangeError
}

// --- 2. The trampoline. ---
// Idea: instead of CALLING the next step (which grows the stack), a
// function RETURNS a description of "what to do next" -- a thunk, i.e.
// a continuation as a zero-arg function. Control returns to a
// driver loop that keeps the stack flat and calls the next thunk itself.
//
// The recursion becomes a chain of returns; the LOOP supplies the depth.
const trampoline = (fn) => (...args) => {
  let result = fn(...args)
  
  // each bounce pops back to here
  while (typeof result === 'function') result = result()

  return result
}

// Same computation, but tail calls become RETURNED thunks (no growth).
function sumStep (n, acc = 0) {
  if (n === 0) return acc
  return () => sumStep(n - 1, acc + n) // hand the next step back to the loop
}

const sum = trampoline(sumStep)
console.log('2. trampolined:', sum(100_000)) // 500000500000, flat stack

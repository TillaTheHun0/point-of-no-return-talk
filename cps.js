// Continuation-Passing Style
//
// Big idea: instead of RETURNING a value to the caller, a function
// receives an extra argument `k` -- the continuation, "what to do next
// with the result" -- and CALLS it instead of returning.
//
// The continuation is the $ra (return address) turned into a value.

// --- Direct style: the function returns. ---
function factorial (n) {
  if (n <= 1) return 1
  return n * factorial(n - 1)
}

// --- CPS: the function never returns; it calls `k`. ---
// Note every call is now in tail position -- there is nothing left to
// do after it, because "what's left to do" lives inside the continuation.
function factorialCps (n, k) {
  if (n <= 1) return k(1)
  return factorialCps(n - 1, (result) => k(n * result))
}

console.log(factorial(5)) // 120

// We kick it off by handing in the FINAL continuation: what to do with
// the answer once the whole computation lands.
factorialCps(5, (answer) => console.log(answer)) // 120

// CPS makes control flow first-class. Here's `add` and `square` chained
// purely by passing continuations -- no `return` value is ever read by
// the caller; results only ever flow forward into the next `k`.
const add = (a, b, k) => k(a + b)
const square = (x, k) => k(x * x)

add(2, 3, (sum) =>
  square(sum, (squared) =>
    console.log(squared)
  )) // (2+3)^2 = 25

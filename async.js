// callbacks -> Promises -> async/await.
// each step hides the absence of a usable `return` in
// asynchronous code. The event loop can't BLOCK waiting for a value,
// so a slow op can't just `return` it -- the calling frame is long gone.

// Pretend this is a slow I/O call (a DB read, a fetch, etc).
const slowDouble = (n, k) => setTimeout(() => k(n * 2), 10)

// --- 1. Callbacks: this IS continuation-passing style by another name. ---
// "What to do next" is passed in. Nest a few and you get callback hell --
slowDouble(5, (a) =>
  slowDouble(a, (b) =>
    slowDouble(b, (c) =>
      console.log('callbacks:', c)))) // 40

// --- 2. Promises: the continuation becomes a first-class object. ---
// `.then(k)` is literally "register a continuation". The Promise owns
// the bookkeeping and coordinates with runtime ie. error bubbling
const slowDoubleP = (n) =>
  new Promise((resolve) => setTimeout(() => resolve(n * 2), 10))

slowDoubleP(5)
  .then((a) => slowDoubleP(a))
  .then((b) => slowDoubleP(b))
  .then((c) => console.log('promises:', c)) // 40

// --- 3. async/await: syntactic sugar that lets you WRITE `return`-style
// synchronous-looking code over machinery that fundamentally does not
// return. `await` is a `return`-shaped hole; the engine slices the
// function at each `await` into continuation chunks and resumes later.
async function run () {
  const a = await slowDoubleP(5)
  const b = await slowDoubleP(a)
  const c = await slowDoubleP(b)
  console.log('async/await:', c) // 40
  return c // <- a real `return`... that actually resolves a Promise.
}

run().then((value) => console.log('the "return" was really a Promise of', value))

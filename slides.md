---
title: The Point of No `return`
theme: default
info: |
  `return` is ubiquitous. This talk is about what it buys you, what it costs you,
  and what it looks like when you weaken it or remove it.
---

# The Point of No `return`

<!--
50 minutes content + 10 minutes Q&A.

Open with intent.

Say:
"You’ve written `return` so many times it’s basically invisible."
"It’s ubiquitous."

Set the frame:
"This isn’t a language tour."
"I’m not here to convince you `return` is bad."
"I’m here to make it visible as a design decision, and then show you what changes when you weaken it or remove it."

"`return` is a design decision, not a law of nature. Like most design decisions, it encodes constraints."
-->

---

## Synopsis

- `return` is a design decision.
- like any design decision, it comes with tradeoffs
- Sometimes, those tradeoffs aren't worth it

<!--
Keep it simple.

Say:
"We’re going to do two things."
"First: what is `return`, mechanically?"
"Second: what constraints does that impose?"

Then:
"Once you can see the constraint, async and distributed patterns stop feeling like magic."
-->

---

## Agenda

- The point of `return`
- What is `return`
- `return` as sugar
- Emulating `return` in a return-less world
- The point of no `return`

<!--
Signal to web devs:
“If you’ve ever hit stack overflow, callback hell, or ‘why is this hard to distribute’, you’ve already met this.”

Keep expectations tight:
"We’re going to start at the machine, then climb into JS async, and end with actors."
-->

---
layout: image-right
image: /goto.png
backgroundSize: contain
---

## Dijkstra and `goto`

He was worried about codebases that you couldn't reason about.

- unstructured jumps make control flow hard to follow
- hard-to-follow control flow becomes hard-to-reason-about state

<!--
Say:
"Dijkstra wrote this in 1968."
"People were already feeling the same thing we feel today in big codebases:"
"if the code doesn’t constrain the possible states, you can’t reason about it without executing it."

Land it:
"Messy control flow turns into messy state."
-->

---

## Language design as constraints

Every language design decision is a set of constraints.

- what is easy?
- what is possible?
- what is hard?

Call/`return` is one of the biggest constraints we rely on.

<!--
Borrow your blog wording:
“Constraints create guard rails.”

Say:
"Language design is: what you make easy, what you make possible, and what you make hard."
"Call/`return` is one of the biggest guard rails we rely on."
-->

---

## What `return` is in Assembly

```asm
jal factorial   # jump + stash next PC into $ra
...
jr  $ra         # jump back to saved address
```

There is no `return` instruction.

<!--
Command:
  printf 'exit\n' | spim -file factorial.mips.s

Say:
"At the machine level, `return` is `jr $ra`."

Brief walkthrough (keep it short):
- A register is a tiny, fixed-size storage slot on the CPU. Think "named scratch space".
- MIPS calling convention highlights:
  - `$a0` holds the first argument to a function
  - `$v0` holds the return value
  - `$ra` holds the return address (the continuation at the machine level)
  - `$sp` is the stack pointer

Point at the code and narrate:
- `li $a0, 5` puts the argument 5 into the first-argument register
- `jal factorial` jumps to `factorial` and stashes the next instruction address into `$ra`
- inside `factorial`, we adjust `$sp` and `sw $ra` so nested calls don't overwrite it
- `jr $ra` jumps back to the saved address. That's what high-level `return` compiles down to.

Terminology (use this for the rest of the talk):
The continuation is “what happens next with the result.”
On a CPU it’s literally an address to jump to.

"Calling and returning are two cooperating jumps."
-->

---

## Jump -> Jump -> Return -> ???

`$ra` is the continuation.

It’s “what happens next with the result.”

(On a CPU it’s literally an address to jump to.)

`$ra` only remembers one return point.

Nested calls overwrite it.

So the runtime needs somewhere to save return addresses.

<!--
Say:
“One nested call means you need a place to put the old `$ra`."

Bridge:
"This is why stacks exist. Not as an abstract CS thing. Because `$ra` gets overwritten."
-->

---

## The call stack

The stack of active calls is the call stack.

It’s where the runtime stores continuations for nested calls.

It’s how the runtime answers:

- where am I?
- how did I get here?
- where do I go back to?

<!--
Tie back to Dijkstra:
“This is the ‘coordinate system’ becoming real.”

Say:
"The call stack is the runtime’s answer to 'where am I?'"
"It’s also how the runtime knows where to continue after a function finishes."
-->

---

## Demo: make the call stack visible

```bash
node callstack.js
```

<!--
What you should see:
- push on the way down
- pop on the way up

Say:
“This is `$ra` being saved and restored.”

"Each frame is a saved continuation plus locals."
-->

---

## `return` gives you a lot "for free"

- the continuation is implicit (the runtime stores it)
- correlation is implicit (the result goes back to the right caller)
- errors bubble back along the same path
- the code reads linearly, because the runtime enforces the waiting

<!--
Say:
"This is why `return` is so nice to program with."
"A lot of coordination is handled by the runtime and the call stack."

Bridge:
"Now we can talk about the cost of those guard rails."
-->

---

## The stack is finite

Each un-returned call holds a frame.

If you keep adding frames, you eventually run out.

<!--
Say:
"Each un-returned call holds a frame."
"So the stack is a bounded resource."

This lands well with web devs. Everyone has seen a stack overflow.
-->

---

## Demo: overflow + trampoline

```bash
node trampoline.js
```

<!--
Call out the two phases:
1) naive recursion: RangeError
2) trampolined: correct result

Say:
"V8 doesn't generally do tail-call optimization, so the overflow is real."
-->

---

## The trampoline (in practice)

```txt
sumStep(...) returns either:
- a value
- a thunk () => nextStep

trampoline loop:
  result = sumStep(...)
  while result is a thunk:
    result = result()
  return result
```

<!--
Say:
“Instead of calling the next step, you return a description of it.”
“The loop owns the depth.”

Bridge to continuations:
"That thunk is the continuation made into a value."
-->

---

## Visual: tail-call recursion vs trampoline

<iframe
  src="/trampoline_vs_naive_callstack.html"
  class="w-full border rounded"
  style="height: 640px;"
></iframe>

<!--
Run it live in the slide.

Say:
"Naive recursion keeps stacking frames and waiting."
"The trampoline returns to a driver loop every step, so it never holds more than one frame."
-->

---

## Ruby

Ruby already treats `return` as optional.

- method value = last evaluated expression
- `return` mostly exists for early exit

<!--
Demo:
  ruby factorial.rb

Say:
"This section is just to make the point that `return` is language policy."
"Ruby already treats it as optional."
-->

---

## Erlang

Erlang doesn’t have a `return` keyword.

- function value = last expression
- tail calls reuse the frame (no stack growth)

<!--
Demo:
  escript factorial.erl
Optional:
  escript factorial.erl 50000

Say:
"Erlang doesn't have a `return` keyword. The value is the last expression."
"And BEAM can reuse the frame on tail calls."
-->

---

## CPS

Continuation-Passing Style makes "what's next" an explicit parameter.

- don’t return a value
- accept `k`: “what to do next with the result”
- call `k`

<!--
Say:
“This is `$ra` as a value.”

Use the consistent definition:
"A continuation is what happens next with the result."
"In CPS, you pass that in as a function."
-->

---

## Demo: CPS

```bash
node cps.js
```

<!--
Keep it concrete:
Direct style returns.
CPS forwards into `k`.

Say:
"In direct style, the continuation is implicit."
"In CPS, it's explicit."

Bridge to JavaScript:
"This should already feel familiar if you've ever written JavaScript, especially in Node."
"A callback is a continuation: what happens next with the result."
"In direct style, the runtime stores that for you (stack / `$ra`). With callbacks, you pass it yourself."
-->

---

## CPS should look familiar

If you have written JavaScript, you've used continuation passing style.

```js
readFile('file.txt', (err, data) => {
  if (err) return handleErr(err)
  nextStep(data)
})
```

<!--
Say:
"That callback is a continuation. It's what happens next with the result."

Then:
"Async forces this shape because the event loop can't keep your call stack around while it waits."
-->

---

## Async

In async code, the event loop can’t block waiting for a return value.

So the “caller waiting on a callee” mental model breaks.

<!--
Say:
“The calling frame is gone.”

Say:
"That's the core reason async can't use `return` the way you want."

Tie-back:
"So you carry the continuation yourself. In JS, that starts as callbacks."
-->

---

## Emulate `return`

- callbacks: continuation-passing style (CPS)
- Promises: `.then(k)` CPS that looks more like `return` and error bubbling OOTB
- `async`/`await`: syntax sugar that hides the continuation

<!--
Say:
“With callbacks, you don’t specify where to return back to.”
“You specify where to jump to next.”

Then:
“Promises and `await` are mostly about making that easier to read and compose.”

Bring it back to the definition:
"Callbacks are continuations."
"Promises are a continuation registry with an error channel."
"`await` is syntax that hides the continuation passing."
-->

---

## Demo: callbacks → promises → async/await

```bash
node async.js
```

<!--
Say:
“That `return` resolved a Promise. It didn’t return to a waiting caller.”

Optional:
"You can treat `async function` as: it returns a Promise immediately, and the continuation is scheduled to run later."
-->

---

## The point of no `return`

This is a play on words.

1. `return` implies temporal coupling: the caller waits; caller is _blocked_.
2. Most runtimes also leverage shared resources: same thread, same stack.

The point of **not** using `return` as a fundamental design principle is that you
can shed those constraints.

That matters when you're building distributed systems that need fault tolerance
and high concurrency.

<!--
Say:
"The wordplay is: you stop relying on `return`, and you also can't rely on a single call stack in a distributed system."

Say:
"So you make the continuation explicit, and you design around message passing."

Say:
"This is how you shed temporal coupling and shared fate."
-->

---

## Actors

Actors remove `return`.

- no shared state
- only async messages
- replies are messages to an address

<!--
Say:
“Actors remove temporal coupling and shared fate.”
“But you pay in coordination.”

Say:
"You stop emulating a call stack across boundaries."
"You design around message passing instead."
-->

---

## If you remove `return`, what replaces it?

You make the missing pieces explicit.

- where should the reply go? (`reply_to` / `From`)
- which request is this for? (correlation id)
- how long do you wait? (timeout)

<!--
This is the main educational bridge.

Say:
“In a single thread, the stack is your correlation id.”
“In a distributed system, you have to carry it yourself.”

Say:
"This is what people mean when they say 'coordination'."
-->

---

## Ask / Reply pattern

Request:

- include `From`
- include `RequestId`

Reply:

- send `{RequestId, Value}` back to `From`

<!--
Keep it concrete:
“This is `return`, but explicit.”

`{report, To}` is the reply_to example.

"Direct style hides the continuation in the stack."
"Here, the continuation is: send a reply message."
-->

---

## Demo: actor mailbox

```bash
escript actor.erl
```

<!--
Call out what you see:
- two counters, same code, separate state
- logger prints values from different PIDs

Say:
"Notice what's missing: nobody returns anything to a caller."
"The only way values move is forward, as messages."
-->

---

## What you gain

Once you shed temporal coupling and shared fate:

- actors can run on different host machines
- they don't need to share a runtime
- scaling becomes "add more nodes" rather than "make one node bigger"

<!--
Say:
"If all you need is message passing, you can move pieces around."
"You can scale horizontally with less coordination than shared-state designs."

Keep it honest:
"You still have coordination. It's just explicit and local to the protocol." 
-->

---

## Does this sound familiar?

Independent nodes.

Message passing.

Protocols that add constraints.

That's the internet.

<!--
This is the "aha" moment.

Say:
"The internet is a massive message-passing system."
"Nothing shares a call stack. Nothing shares memory."
"TCP/IP is the protocol stack that makes message passing usable at scale."
"It follows many of the same design tenants of an actor oriented system: independent nodes, message passing, and protocols that add constraints."

"Actors are what it looks like when you design your system the same way: around messages and explicit coordination."
-->

---

## In a nutshell

`return` is a design decision.

It encodes a set of constraints.

It makes some things easy.

It also makes some things harder, especially when you want:

- loose coordination
- concurrency
- distribution

<!--
Close:
"Once you understand the constraints, you can decide when they are worth it."
"And you can design systems without `return` as a fundamental principle when you want distribution and concurrency."

"You already write continuation passing code every day."
"Actors are what it looks like when you stop emulating `return` and lean into message passing." 
-->

---

# Q&A

<!--
10 minutes.
-->

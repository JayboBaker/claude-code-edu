# 05 · Execute — repro first, then fix

Goal: deliver the change the right way — **write the failing test that
reproduces the bug first**, watch it go red, then make it green.

## Do this

```
/atg:executing-jira-tickets
```

The skill assesses complexity and recommends an execution shape (for a
one-file fix like this, **single-fire** is right) then dispatches. Whatever the
shape, insist on the discipline:

1. **Reproduce.** Add a test to the test suite of the service your ticket names
   as the root cause (`services/<service>/test/`), feeding it the triggering
   input from your diagnosis — the request shape that should return a quote but
   doesn't. Run it; it should **fail** with the same error you saw in NR. This
   is the local, deterministic proof that you've found *the* bug.

   ```bash
   pnpm --filter @cc-edu/<service> test
   ```

2. **Fix.** Make the code robust to that input — handle the case gracefully
   instead of letting it throw. For every scenario in the bank the fix is small
   and local; if you find yourself rewriting a service, re-read the ticket.

3. **Green.** The new test passes; the existing tests still pass.

## Why repro-first

The bug shipped *past CI* precisely because no test covered this input. "The
code looks fixed" is not proof. A failing-then-passing test is the artifact that
turns a guess into a verified fix — and it stops this bug ever regressing.

## Checkpoint

- A new test existed, was **red**, and is now **green**.
- `make test` is fully green.

Next: **`docs/06-validate.md`**.

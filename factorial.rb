# `return` exists but is the exception, not the rule.
# A method's value is its LAST evaluated expression.

# Idiomatic Ruby — no `return` keyword anywhere.
def factorial(n)
  if n <= 1
    1            # this expression's value becomes the method's value
  else
    n * factorial(n - 1)
  end
end

# `return` shows up only when you want to bail out EARLY.
def factorial_guarded(n)
  return :error if n < 0   # early exit — the one job `return` keeps
  n <= 1 ? 1 : n * factorial_guarded(n - 1)
end

# Proof that "everything is an expression": even `if` evaluates to a value.
x = if 2 > 1 then "yes" else "no" end
puts x                      # yes
puts factorial(1)           # 120
puts factorial_guarded(-3)  # error

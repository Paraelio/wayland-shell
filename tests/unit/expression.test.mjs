import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Expression = require("../../src/lib/expression.js")

function value(text) {
    const result = Expression.evaluate(text)
    assert.equal(result.ok, true, result.error)
    return Number(result.value)
}

test("expression respects precedence and parentheses", () => {
    assert.equal(value("2 + 3 * 4"), 14)
    assert.equal(value("(2 + 3) * 4"), 20)
    assert.equal(value("2 ^ 3 ^ 2"), 512)
    assert.equal(value("-3 + 5"), 2)
})

test("expression supports functions, constants and factorial", () => {
    assert.equal(value("sqrt(9)"), 3)
    assert.equal(value("5!"), 120)
    assert.ok(Math.abs(value("sin(pi / 2)") - 1) < 1e-9)
    assert.ok(Math.abs(value("log(100)") - 2) < 1e-9)
    assert.ok(Math.abs(value("ln(e)") - 1) < 1e-9)
})

test("expression reports invalid input", () => {
    for (const text of ["1 / 0", "2 +", "foo(2)", "(-1)!", "sqrt(-1)", "1 2"]) {
        const result = Expression.evaluate(text)
        assert.equal(result.ok, false, text)
        assert.ok(result.error.length > 0, text)
    }
})

test("expression formats without floating noise", () => {
    assert.equal(Expression.evaluate("0.1 + 0.2").value, "0.3")
    assert.equal(Expression.evaluate("4 / 2").value, "2")
})

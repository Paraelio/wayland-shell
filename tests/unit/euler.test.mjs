import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Euler = require("../../src/lib/euler.js")

const PAGE = `<html><body>
<h2>Problem 42</h2>
<div class="problem_content" role="problem">
  <p>Find &amp; count the <b>nested</b> values.</p>
  <div class="center"><p>1 &lt; 2</p></div>
  <p>Second paragraph.</p>
</div>
</body></html>`

test("euler.parse keeps nested problem content as text", () => {
    const problem = Euler.parse(PAGE, 42)
    assert.equal(problem.number, 42)
    assert.equal(problem.title, "Problem 42")
    assert.match(problem.description, /Find & count the nested values/)
    assert.match(problem.description, /1 < 2/)
    assert.match(problem.description, /Second paragraph/)
    assert.equal(problem.link, "https://projecteuler.net/problem=42")
})

test("euler.parse does not fail on a missing content block", () => {
    const problem = Euler.parse("<h2>Only a title</h2>", 7)
    assert.equal(problem.title, "Only a title")
    assert.equal(problem.description, "")
})

import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Search = require("../../src/lib/search.js")

test("search escapes glob metacharacters", () => {
    assert.equal(Search.globEscape("a*b?[c]"), "a\\*b\\?\\[c\\]")
    assert.equal(Search.globEscape("plain"), "plain")
})

test("search builds a find command without a shell", () => {
    assert.deepEqual(
        Search.buildFindArgs("/tmp/with space", "re[port", 2),
        ["find", "/tmp/with space", "-maxdepth", "2", "-iname", "*re\\[port*", "-print"]
    )
})

test("search parses and bounds find output", () => {
    const parsed = Search.parseFindOutput("/a/one.txt\n/b/two.txt\n\n", 1)
    assert.equal(parsed.length, 1)
    assert.deepEqual(parsed[0], { path: "/a/one.txt", name: "one.txt", isFile: true })
})

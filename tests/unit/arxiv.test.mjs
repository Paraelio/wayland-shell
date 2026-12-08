import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Arxiv = require("../../src/lib/arxiv.js")

const FEED = `<?xml version="1.0"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <entry>
    <id>http://arxiv.org/abs/1234.5678v1</id>
    <published>2026-01-02T03:04:05Z</published>
    <title>  A &amp; B
      on things  </title>
    <summary>Short summary.</summary>
    <author><name>Ada Lovelace</name></author>
    <author><name>Alan Turing</name></author>
  </entry>
  <entry>
    <id>http://arxiv.org/abs/9999.0001v2</id>
    <published>2026-02-03T00:00:00Z</published>
    <title>Second</title>
    <summary>${"x".repeat(250)}</summary>
    <author><name>Grace Hopper</name></author>
  </entry>
</feed>`

test("arxiv.parse extracts entries, authors and entities", () => {
    const items = Arxiv.parse(FEED)
    assert.equal(items.length, 2)
    assert.equal(items[0].title, "A & B on things")
    assert.deepEqual(items[0].authors, ["Ada Lovelace", "Alan Turing"])
    assert.equal(items[0].published, "2026-01-02")
    assert.equal(items[0].link, "http://arxiv.org/abs/1234.5678v1")
    assert.ok(items[1].summary.endsWith("..."))
    assert.equal(items[1].summary.length, 203)
})

test("arxiv.parse tolerates malformed input", () => {
    assert.deepEqual(Arxiv.parse(""), [])
    assert.deepEqual(Arxiv.parse("<feed>nonsense</feed>"), [])
})

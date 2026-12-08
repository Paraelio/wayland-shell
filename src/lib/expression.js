// Small recursive-descent expression evaluator used by the launcher.
// Supports + - * / % ^, parentheses, factorial, constants and a few functions.

function tokenize(input) {
    const tokens = []
    let i = 0
    const text = input || ""
    while (i < text.length) {
        const c = text[i]
        if (/\s/.test(c)) { i++; continue }
        if (/[0-9.]/.test(c)) {
            let j = i
            while (j < text.length && /[0-9.eE]/.test(text[j])) {
                // Consume a sign only directly after an exponent marker.
                if ((text[j] === "e" || text[j] === "E")
                        && (text[j + 1] === "+" || text[j + 1] === "-"))
                    j++
                j++
            }
            const raw = text.substring(i, j)
            const value = Number(raw)
            if (!isFinite(value))
                throw new Error("invalid number: " + raw)
            tokens.push({ type: "number", value: value })
            i = j
            continue
        }
        if (/[A-Za-z_]/.test(c)) {
            let j = i
            while (j < text.length && /[A-Za-z0-9_]/.test(text[j])) j++
            tokens.push({ type: "name", value: text.substring(i, j).toLowerCase() })
            i = j
            continue
        }
        if ("+-*/%^!()".includes(c)) {
            tokens.push({ type: c })
            i++
            continue
        }
        throw new Error("unexpected character: " + c)
    }
    return tokens
}

function evaluate(text) {
    try {
        const tokens = tokenize(text)
        let pos = 0

        function peek() { return tokens[pos] }
        function take(type) {
            const token = tokens[pos]
            if (!token || token.type !== type)
                throw new Error("expected " + type)
            pos++
            return token
        }

        function parseExpression() {
            let value = parseTerm()
            while (peek() && (peek().type === "+" || peek().type === "-")) {
                const op = tokens[pos++].type
                const rhs = parseTerm()
                value = op === "+" ? value + rhs : value - rhs
            }
            return value
        }

        function parseTerm() {
            let value = parsePower()
            while (peek() && (peek().type === "*" || peek().type === "/" || peek().type === "%")) {
                const op = tokens[pos++].type
                const rhs = parsePower()
                if (op === "*") value *= rhs
                else if (op === "/") {
                    if (rhs === 0) throw new Error("division by zero")
                    value /= rhs
                } else {
                    if (rhs === 0) throw new Error("modulo by zero")
                    value %= rhs
                }
            }
            return value
        }

        function parsePower() {
            const base = parseUnary()
            if (peek() && peek().type === "^") {
                pos++
                return Math.pow(base, parsePower())
            }
            return base
        }

        function parseUnary() {
            if (peek() && (peek().type === "+" || peek().type === "-")) {
                const op = tokens[pos++].type
                const value = parseUnary()
                return op === "-" ? -value : value
            }
            return parsePostfix()
        }

        function parsePostfix() {
            let value = parsePrimary()
            while (peek() && peek().type === "!") {
                pos++
                if (value < 0 || Math.floor(value) !== value)
                    throw new Error("factorial requires a non-negative integer")
                let fact = 1
                for (let n = 2; n <= value; n++) fact *= n
                value = fact
            }
            return value
        }

        function parsePrimary() {
            const token = peek()
            if (!token)
                throw new Error("unexpected end of expression")
            if (token.type === "number") {
                pos++
                return token.value
            }
            if (token.type === "(") {
                pos++
                const value = parseExpression()
                take(")")
                return value
            }
            if (token.type === "name") {
                pos++
                const name = token.value
                if (name === "pi") return Math.PI
                if (name === "e") return Math.E
                if (peek() && peek().type === "(") {
                    pos++
                    const arg = parseExpression()
                    take(")")
                    switch (name) {
                        case "sqrt": if (arg < 0) throw new Error("sqrt of a negative number"); return Math.sqrt(arg)
                        case "sin": return Math.sin(arg)
                        case "cos": return Math.cos(arg)
                        case "tan": return Math.tan(arg)
                        case "log": if (arg <= 0) throw new Error("log requires a positive number"); return Math.log10(arg)
                        case "ln": if (arg <= 0) throw new Error("ln requires a positive number"); return Math.log(arg)
                        case "abs": return Math.abs(arg)
                        default: throw new Error("unknown function: " + name)
                    }
                }
                throw new Error("unknown constant: " + name)
            }
            throw new Error("unexpected token: " + token.type)
        }

        const result = parseExpression()
        if (pos !== tokens.length)
            throw new Error("unexpected trailing input")
        if (!isFinite(result))
            throw new Error("result is not finite")
        return { ok: true, value: format(result) }
    } catch (e) {
        return { ok: false, error: String(e.message || e) }
    }
}

function format(value) {
    if (Number.isInteger(value))
        return String(value)
    return String(Number(value.toPrecision(12)))
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { evaluate: evaluate, tokenize: tokenize, format: format }
}

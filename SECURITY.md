# Security policy

## Supported versions

Only the `main` branch is supported. There are no released versions yet.

## Reporting a vulnerability

Please report security issues privately through GitHub:

1. Open the repository's **Security** tab.
2. Choose **Report a vulnerability** (GitHub Security Advisories).

Do not open a public issue for a vulnerability before it is fixed. Include a
description, the affected file, steps to reproduce, and the impact if known.

## Scope

Paraelio Shell runs with the user's session privileges and launches external tools.
Relevant areas include command construction and argument handling, file and
path handling, clipboard and screen-capture data, HTTP responses from external
APIs, and the scripts in `scripts/`.

## Response

Reports are reviewed on a best-effort basis. Confirmed issues are fixed on
`main` and credited in the advisory unless the reporter asks otherwise.

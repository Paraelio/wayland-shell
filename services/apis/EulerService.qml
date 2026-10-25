pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var problem: null
    property bool loading: false

    function fetchRandom() {
        if (proc.running) return
        loading = true
        
        const num = Math.floor(Math.random() * 900) + 1
        
        const pyScript = `
import urllib.request, http.cookiejar, re, json, os, hashlib, html

try:
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    HAS_MPL = True
except ImportError:
    HAS_MPL = False

num = ${num}
url = "https://projecteuler.net/problem=" + str(num)

cj = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))

headers = {
    'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64; rv:109.0) Gecko/20100101 Firefox/119.0',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.5',
}

try:
    req = urllib.request.Request(url, headers=headers)
    page = opener.open(req, timeout=15).read().decode('utf-8')

    title_match = re.search(r'<h2>(.*?)</h2>', page, re.DOTALL)
    title = title_match.group(1).strip() if title_match else "Untitled"

    content_match = re.search(r'<div class="problem_content"[^>]*>(.*?)</div>', page, re.DOTALL)
    if content_match:
        text = content_match.group(1)
        text = html.unescape(text)
        
        def repl_block(m):
            formula = m.group(1)
            if not formula: return ""
            if not HAS_MPL: return "<b>[" + formula + "]</b>"
            
            safe_name = hashlib.md5(formula.encode('utf-8')).hexdigest()
            img_path = "/tmp/euler_math_" + safe_name + ".png"

            if not os.path.exists(img_path):
                try:
                    fig = plt.figure(figsize=(0.01, 0.01), dpi=200)
                    fig.text(0, 0, "$" + formula + "$", fontsize=12, color='white')
                    fig.savefig(img_path, format='png', bbox_inches='tight', pad_inches=0.05, transparent=True)
                    plt.close(fig)
                except Exception:
                    return "<b>[" + formula + "]</b>"

            return '<img src="file://' + img_path + '" width="' + str(len(formula)*10) + '" height="30">'

        def repl_inline(m):
            formula = m.group(1)
            if not formula: return ""
            if not HAS_MPL: return "<b>[" + formula + "]</b>"
            
            safe_name = hashlib.md5(formula.encode('utf-8')).hexdigest()
            img_path = "/tmp/euler_math_" + safe_name + ".png"

            if not os.path.exists(img_path):
                try:
                    fig = plt.figure(figsize=(0.01, 0.01), dpi=200)
                    fig.text(0, 0, "$" + formula + "$", fontsize=12, color='white')
                    fig.savefig(img_path, format='png', bbox_inches='tight', pad_inches=0.05, transparent=True)
                    plt.close(fig)
                except Exception:
                    return "<b>[" + formula + "]</b>"

            return '<img src="file://' + img_path + '" width="' + str(len(formula)*8) + '" height="25">'

        text = re.sub(r'\\$\\$(.*?)\\$\\$', repl_block, text, flags=re.DOTALL)
        text = re.sub(r'\\\\\\((.*?)\\\\\\)', repl_inline, text, flags=re.DOTALL)
        
        text = text.replace('<p>', '<br>').replace('</p>', '<br>')
        text = text.replace('<br>', '<br/>')
        text = re.sub(r'<(?!/?img|br/|b>|/b>|i>|/i>)[^>]+>', '', text)
        text = re.sub(r'(<br/>\\s*){3,}', '<br/><br/>', text)
        text = text.strip()
    else:
        text = "Description not available."

    print(json.dumps({
        "number": num,
        "title": title,
        "description": text,
        "link": url
    }))
except Exception as e:
    print(json.dumps({"error": str(e)}))
`
        proc.command = ["python3", "-c", pyScript]
        proc.running = true
    }

    property Process proc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (data.error) {
                        console.warn("[euler] Python error:", data.error)
                        root.problem = null
                    } else {
                        root.problem = data
                    }
                } catch (e) {
                    console.warn("[euler] JSON error:", e)
                    root.problem = null
                }
                root.loading = false
            }
        }
    }

    Component.onCompleted: fetchRandom()
}
// Command builders for capture helpers.
//
// Every value that comes from the environment (geometry/output paths, audio
// device names) is passed as a positional argument. The shell script text is
// fixed.

// `geometry` comes from the native region selector. The legacy handshake flow
// leaves it empty and writes the geometry to `geometryFile` instead.
function recordingCommand(options) {
    options = options || {}
    const script = 'geometry=$1; output=$2; geometryFile=$3; shift 3; '
        + 'if [ -z "$geometry" ]; then geometry=$(cat "$geometryFile"); fi; '
        + 'wf-recorder -g "$geometry" -f "$output" "$@"'
    const argv = [
        "sh", "-c", script, "paraelio-shell-capture",
        String(options.geometry || ""),
        String(options.outputPath || ""),
        String(options.geometryFile || "")
    ]
    if (options.mouse)
        argv.push("-C")
    if (options.mic)
        argv.push("--audio=" + options.mic)
    if (options.monitor)
        argv.push("--audio=" + options.monitor)
    return argv
}

function screenshotCopyCommand(imagePath) {
    return [
        "sh", "-c", 'wl-copy --type image/png < "$1"',
        "paraelio-shell-capture", String(imagePath || "")
    ]
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        recordingCommand: recordingCommand,
        screenshotCopyCommand: screenshotCopyCommand
    }
}

// Command builders for capture helpers.
//
// Every value that comes from the environment (geometry/output paths, audio
// device names) is passed as a positional argument. The shell script text is
// fixed.

function recordingCommand(geometryFile, outputPath, options) {
    options = options || {}
    const script = 'geometry=$1; output=$2; shift 2; '
        + 'wf-recorder -g "$(cat "$geometry")" -f "$output" "$@"'
    const argv = [
        "sh", "-c", script, "quickmuse-capture",
        String(geometryFile || ""), String(outputPath || "")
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
        "quickmuse-capture", String(imagePath || "")
    ]
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        recordingCommand: recordingCommand,
        screenshotCopyCommand: screenshotCopyCommand
    }
}

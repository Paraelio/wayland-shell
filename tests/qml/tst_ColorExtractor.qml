import QtQuick
import QtTest
import "../../src/services/media"

TestCase {
    id: testCase
    name: "ColorExtractorSampling"
    when: windowShown

    ColorExtractor {
        id: extractor
        source: "file:///home/reinhack/.config/quickshell/muse/assets/placeholder.png"
    }

    function test_extracts_without_external_tools() {
        tryVerify(() => String(extractor.dominant).toLowerCase() !== "#6c7a9c", 5000)
        verify(/^#[0-9a-f]{6}$/.test(String(extractor.dominant).toLowerCase()))
        console.log("dominant", extractor.dominant)
    }
}

import QtQuick

Item {
    id: root
    objectName: "stubSceneViewer"

    enum FillMode { STRETCH, ASPECTFIT, ASPECTCROP }

    property url source
    property string assets
    property int fps: 15
    property int fillMode: 2
    property bool muted: false
    property bool cachePasses: true
    property bool shareGpu: true
    property bool mirrorScene: false
    property real speed: 1.0
    property string userProperties: ""
    property real volume: 0
    property bool playing: false
    property int playCount: 0
    property int pauseCount: 0

    signal firstFrame()
    signal renderScaleChanged()

    function play() {
        playCount++;
        playing = true;
    }
    function pause() {
        pauseCount++;
        playing = false;
    }
    function needsResize() { return false; }
    function setAcceptMouse(value) {}
    function setAcceptHover(value) {}
    function centerPointer() {}
}

import QtQuick 2.5
import com.github.catsout.wallpaperEngineKde 1.2
import ".."

Item{
    id: sceneItem
    anchors.fill: parent
    property alias source: player.source
    property string assets: "assets"
    property int displayMode: background.displayMode
    property string userPropsJson: background.userPropsJson
    // 0 fps means "pause after settling": render at a modest rate until the
    // scene is loaded and has run for settleDelayMs, then stop on the last
    // rendered frame. Playing again repeats the settle window.
    readonly property int settleFps: 15
    property int settleDelayMs: 3000
    property bool _wantPlay: false
    property bool _rendering: false
    property var volumeFade: Common.createVolumeFade(
        sceneItem, 
        Qt.binding(function() { return background.mute ? 0 : background.volume; }),
        (volume) => { player.volume = volume / 100.0; }
    )

    onDisplayModeChanged: {
        if(displayMode == Common.DisplayMode.Scale)
            player.fillMode = SceneViewer.STRETCH;
        else if(displayMode == Common.DisplayMode.Aspect)
            player.fillMode = SceneViewer.ASPECTFIT;
        else if(displayMode == Common.DisplayMode.Crop)
            player.fillMode = SceneViewer.ASPECTCROP;
    }

    onUserPropsJsonChanged: {
        // Reloading user properties redraws the scene; let it settle again.
        if (background.fps <= 0 && _wantPlay) {
            if (!_rendering) {
                volumeFade.start();
                player.play();
                _rendering = true;
            }
            settleTimer.restart();
        }
    }

    Timer {
        id: settleTimer
        interval: sceneItem.settleDelayMs
        repeat: false
        onTriggered: {
            if (background.fps > 0 || !sceneItem._wantPlay || !sceneItem._rendering) return;
            sceneItem._rendering = false;
            volumeFade.stop();
            player.pause();
        }
    }

    // Force fillMode update on background.displayMode change
    Timer {
        id: displayModeFixTimer
        interval: 50
        repeat: false
        onTriggered: sceneItem.displayModeChanged()
    }
    Connections {
        target: background
        function onDisplayModeChanged() {
            displayModeFixTimer.restart();
        }
        function onFpsChanged() {
            if (background.fps > 0) {
                settleTimer.stop();
                if (sceneItem._wantPlay && !sceneItem._rendering) {
                    volumeFade.start();
                    player.play();
                    sceneItem._rendering = true;
                }
            } else if (sceneItem._wantPlay) {
                if (!sceneItem._rendering) {
                    volumeFade.start();
                    player.play();
                    sceneItem._rendering = true;
                }
                settleTimer.restart();
            }
        }
    }

    Timer {
        id: resizeTimer
        interval: 100
        onTriggered: {
            if (player.needsResize()) background.recreateScene(sceneItem);
        }
    }

    SceneViewer {
        id: player
        anchors.fill: parent
        fps: background.fps > 0 ? background.fps : sceneItem.settleFps
        muted: background.mute
        cachePasses: background.cacheScenePasses
        shareGpu: background.shareGpuContext
        mirrorScene: background.mirrorScene
        speed: background.speed
        assets: sceneItem.assets
        userProperties: sceneItem.userPropsJson
        onWidthChanged: resizeTimer.restart()
        onHeightChanged: resizeTimer.restart()
        onRenderScaleChanged: resizeTimer.restart()
        Component.onCompleted: {
            player.setAcceptMouse(true);
            player.setAcceptHover(true);
        }

        Connections {
            target: player
            function onFirstFrame() {
                background.sig_backendFirstFrame('scene');
                if (background.fps <= 0 && sceneItem._wantPlay) {
                    // Loading finished: start the settle window from the first frame.
                    if (!sceneItem._rendering) {
                        volumeFade.start();
                        player.play();
                        sceneItem._rendering = true;
                    }
                    settleTimer.restart();
                }
            }
        }
    }

    Component.onCompleted: {
        background.nowBackend = 'scene';
        sceneItem.displayModeChanged();
    }
    function play() {
        sceneItem._wantPlay = true;
        sceneItem._rendering = true;
        volumeFade.start();
        player.play();
        if (background.fps <= 0) settleTimer.restart();
        else settleTimer.stop();
    }
    function pause() {
        sceneItem._wantPlay = false;
        sceneItem._rendering = false;
        settleTimer.stop();
        volumeFade.stop();
        player.pause();
    }
    
    function getMouseTarget() {
        return Qt.binding(function() { return player; })
    }

    function resetPointer() {
        player.centerPointer()
    }
}

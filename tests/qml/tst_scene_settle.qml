import QtQuick
import QtTest
import "../../plugin/contents/ui" as Wallpaper
import "../../plugin/contents/ui/backend" as Backend

TestCase {
    id: testCase
    name: "SceneSettle"
    when: windowShown
    width: 320
    height: 240

    Item {
        id: background
        property int fps: 0
        property int displayMode: Wallpaper.Common.DisplayMode.Crop
        property bool mute: true
        property real volume: 100
        property string userPropsJson: ""
        property bool cacheScenePasses: true
        property bool shareGpuContext: true
        property bool mirrorScene: false
        property real speed: 1.0
        property string nowBackend
        signal sig_backendFirstFrame(string backend)
        function recreateScene(scene) {}
    }

    Component {
        id: sceneComponent
        Backend.Scene {
            anchors.fill: parent
        }
    }

    function init() {
        background.fps = 0;
        background.userPropsJson = "";
    }

    function createScene(properties) {
        const item = createTemporaryObject(sceneComponent, testCase, properties || {});
        verify(item);
        const viewer = item.children.find(child => child.objectName === "stubSceneViewer");
        verify(viewer);
        return { item, viewer };
    }

    function test_zeroFpsSettlesThenPauses() {
        const { item, viewer } = createScene({ settleDelayMs: 80 });
        compare(viewer.fps, 15);
        item.play();
        verify(viewer.playing);
        compare(viewer.playCount, 1);
        wait(20);
        verify(viewer.playing);
        tryVerify(() => !viewer.playing, 500);
        compare(viewer.pauseCount, 1);
    }

    function test_firstFrameRestartsSettleWindow() {
        const { item, viewer } = createScene({ settleDelayMs: 150 });
        item.play();
        wait(70);
        viewer.firstFrame();
        wait(110);
        verify(viewer.playing);
        tryVerify(() => !viewer.playing, 500);
        compare(viewer.pauseCount, 1);
    }

    function test_playAgainSettlesAgain() {
        const { item, viewer } = createScene({ settleDelayMs: 60 });
        item.play();
        tryVerify(() => viewer.pauseCount === 1, 500);
        item.play();
        verify(viewer.playing);
        tryVerify(() => viewer.pauseCount === 2, 500);
        verify(!viewer.playing);
    }

    function test_pauseCancelsSettle() {
        const { item, viewer } = createScene({ settleDelayMs: 60 });
        item.play();
        item.pause();
        verify(!viewer.playing);
        compare(viewer.pauseCount, 1);
        wait(150);
        compare(viewer.pauseCount, 1);
    }

    function test_positiveFpsNeverAutoPauses() {
        background.fps = 30;
        const { item, viewer } = createScene({ settleDelayMs: 50 });
        compare(viewer.fps, 30);
        item.play();
        wait(150);
        verify(viewer.playing);
        compare(viewer.pauseCount, 0);
    }

    function test_fpsChangeResumesAndPauses() {
        const { item, viewer } = createScene({ settleDelayMs: 60 });
        item.play();
        tryVerify(() => viewer.pauseCount === 1 && !viewer.playing, 500);

        background.fps = 30;
        tryVerify(() => viewer.playing, 300);
        compare(viewer.fps, 30);

        background.fps = 0;
        tryVerify(() => viewer.pauseCount === 2, 500);
        verify(!viewer.playing);
        compare(viewer.fps, 15);
    }

    function test_userPropsRestartSettle() {
        const { item, viewer } = createScene({ settleDelayMs: 60 });
        item.play();
        tryVerify(() => viewer.pauseCount === 1, 500);
        background.userPropsJson = '{"tint":0.5}';
        tryVerify(() => viewer.playing, 300);
        tryVerify(() => viewer.pauseCount === 2, 500);
        verify(!viewer.playing);
    }
}

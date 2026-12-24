import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class MinigolfApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        var game = new Game();
        return [new MinigolfView(game), new MinigolfDelegate(game)];
    }
}

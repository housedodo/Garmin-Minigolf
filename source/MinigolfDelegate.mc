// Buttons: hold UP/DOWN to aim, START for power and again to shoot, BACK to cancel or quit
// (the round is saved), hold UP to start a new round.
// Touch: drag backwards like a slingshot and let go. Tap to move on after a hole.
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

class MinigolfDelegate extends WatchUi.InputDelegate {
    private const FULL_DRAG = 150.0;
    private const MIN_DRAG = 20.0;

    private var _game;
    private var _from = null;

    function initialize(game) {
        InputDelegate.initialize();
        _game = game;
    }

    function onKeyPressed(event) {
        var key = event.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            var direction = key == WatchUi.KEY_UP ? -1 : 1;
            _game.turnAim(direction);
            MinigolfView.turning = direction;
            MinigolfView.heldTicks = 0;
            return true;
        }
        return false;
    }

    function onKeyReleased(event) {
        var key = event.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            MinigolfView.turning = 0;
            return true;
        }
        return false;
    }

    function onKey(event) {
        var key = event.getKey();
        if (key == WatchUi.KEY_ENTER) {
            _game.press();
            return true;
        }
        // Holding UP opens the menu key: offer to start over.
        if (key == WatchUi.KEY_MENU) {
            MinigolfView.turning = 0;
            _game.cancelPower();
            WatchUi.pushView(new WatchUi.Confirmation("New round?"),
                new NewRoundDelegate(_game), WatchUi.SLIDE_IMMEDIATE);
            return true;
        }
        if (key == WatchUi.KEY_ESC) {
            if (_game.state == Game.POWER) {
                _game.cancelPower();
                return true;
            }
            return false;   // leave the app
        }
        // UP and DOWN are handled above.
        return key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN;
    }

    function onTap(event) {
        if (_game.state == Game.HOLED || _game.state == Game.SCORECARD) {
            _game.press();
        }
        return true;
    }

    // Swallow swipes, so a drag to the right does not close the app.
    function onSwipe(event) {
        return true;
    }

    function onDrag(event) {
        var at = event.getCoordinates();
        if (event.getType() == WatchUi.DRAG_TYPE_START) {
            _game.cancelPower();
            _from = _game.state == Game.AIM ? at : null;
            return true;
        }
        if (_from == null) {
            return true;
        }
        if (_game.state != Game.AIM) {
            _from = null;
            return true;
        }
        var dx = _from[0] - at[0];
        var dy = _from[1] - at[1];
        var length = Math.sqrt(dx * dx + dy * dy);
        if (length >= MIN_DRAG) {
            _game.aim = Math.atan2(dy, dx);
            _game.power = length >= FULL_DRAG ? 1.0 : length / FULL_DRAG;
        } else {
            _game.power = 0.0;
        }
        if (event.getType() == WatchUi.DRAG_TYPE_STOP) {
            _from = null;
            if (length >= MIN_DRAG) {
                _game.shoot();
            }
        }
        return true;
    }
}

class NewRoundDelegate extends WatchUi.ConfirmationDelegate {
    private var _game;

    function initialize(game) {
        ConfirmationDelegate.initialize();
        _game = game;
    }

    function onResponse(response) {
        if (response == WatchUi.CONFIRM_YES) {
            _game.restart();
        }
        return true;
    }
}

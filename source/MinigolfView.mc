import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Timer;
import Toybox.WatchUi;

class MinigolfView extends WatchUi.View {
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const GREEN = 0x1E823C;
    private const WALL = 0xC8A064;

    private var _game;
    private var _timer;

    // Set by the delegate while UP or DOWN is held.
    static var turning = 0;
    static var heldTicks = 0;

    function initialize(game) {
        View.initialize();
        _game = game;
        _timer = new Timer.Timer();
    }

    function onShow() {
        turning = 0;
        _timer.start(method(:onTick), 50, true);
    }

    function onHide() {
        _timer.stop();
    }

    function onTick() as Void {
        if (turning != 0) {
            heldTicks += 1;
            if (heldTicks > 6) {
                _game.turnAim(turning);
            }
        }
        _game.tick();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (_game.state == Game.SCORECARD) {
            drawScorecard(dc);
            return;
        }
        drawCourse(dc);
        drawBall(dc);
        drawHud(dc);
    }

    private function fill(dc, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    }

    private function drawCourse(dc) {
        var hole = _game.hole;

        fill(dc, GREEN);
        dc.fillPolygon(hole[:outline]);

        drawRects(dc, hole[:sand], 0xE6D28C);
        drawRects(dc, hole[:water], 0x2878C8);

        dc.setPenWidth(6);
        fill(dc, WALL);
        drawOutline(dc, hole[:outline]);
        for (var i = 0; i < hole[:blocks].size(); i++) {
            dc.fillPolygon(hole[:blocks][i]);
            drawOutline(dc, hole[:blocks][i]);
        }

        fill(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(hole[:cup][0], hole[:cup][1], _game.CUP_R);
        dc.setPenWidth(3);
        fill(dc, Graphics.COLOR_WHITE);
        dc.drawLine(hole[:cup][0], hole[:cup][1], hole[:cup][0], hole[:cup][1] - 34);
        fill(dc, 0xDC3232);
        dc.fillPolygon([[hole[:cup][0], hole[:cup][1] - 34],
                        [hole[:cup][0] + 20, hole[:cup][1] - 27],
                        [hole[:cup][0], hole[:cup][1] - 20]]);

        if (hole[:mill] != null) {
            var e = _game.millEnds();
            dc.setPenWidth(8);
            fill(dc, 0xF08C28);
            dc.drawLine(e[0], e[1], e[2], e[3]);
            dc.fillCircle(hole[:mill][0], hole[:mill][1], 8);
        }
    }

    private function drawRects(dc, rects, color) {
        fill(dc, color);
        for (var i = 0; i < rects.size(); i++) {
            var r = rects[i];
            dc.fillRectangle(r[0], r[1], r[2] - r[0], r[3] - r[1]);
        }
    }

    private function drawOutline(dc, polygon) {
        var n = polygon.size();
        for (var i = 0; i < n; i++) {
            var a = polygon[i];
            var b = polygon[(i + 1) % n];
            dc.drawLine(a[0], a[1], b[0], b[1]);
        }
    }

    private function drawBall(dc) {
        if (_game.state == Game.AIM || _game.state == Game.POWER) {
            // Dotted aim line, longer with more power.
            var length = 50 + _game.power * 90;
            var cos = Math.cos(_game.aim);
            var sin = Math.sin(_game.aim);
            fill(dc, Graphics.COLOR_WHITE);
            for (var d = 18; d < length; d += 14) {
                dc.fillCircle(_game.x + cos * d, _game.y + sin * d, 3);
            }
        }
        if (_game.state != Game.HOLED) {
            fill(dc, Graphics.COLOR_WHITE);
            dc.fillCircle(_game.x, _game.y, _game.BALL_R);
        }
    }

    private function drawHud(dc) {
        var mid = dc.getWidth() / 2;

        fill(dc, Graphics.COLOR_WHITE);
        dc.drawText(mid, 40, Graphics.FONT_XTINY,
            "Hole " + (_game.holeIndex + 1) + "   Shots " + _game.strokes, CENTER);

        if (_game.power > 0.0 && _game.state == Game.POWER) {
            fill(dc, Graphics.COLOR_DK_GRAY);
            dc.fillRectangle(mid - 80, 426, 160, 12);
            fill(dc, _game.power > 0.75 ? 0xDC3232 : 0xF0C828);
            dc.fillRectangle(mid - 80, 426, (160 * _game.power).toNumber(), 12);
        }

        if (_game.state == Game.HOLED) {
            fill(dc, Graphics.COLOR_BLACK);
            dc.fillRoundedRectangle(mid - 130, 180, 260, 100, 16);
            fill(dc, Graphics.COLOR_WHITE);
            dc.drawText(mid, 212, Graphics.FONT_SMALL, resultName(), CENTER);
            dc.drawText(mid, 254, Graphics.FONT_XTINY,
                _game.strokes + " shots, par " + _game.hole[:par], CENTER);
        }
    }

    private function resultName() {
        var diff = _game.strokes - _game.hole[:par];
        if (_game.strokes == 1) { return "Hole in one!"; }
        if (diff < 0) { return "Birdie"; }
        if (diff == 0) { return "Par"; }
        if (diff == 1) { return "Bogey"; }
        return "Keep trying";
    }

    private function drawScorecard(dc) {
        var mid = dc.getWidth() / 2;
        fill(dc, Graphics.COLOR_WHITE);
        dc.drawText(mid, 80, Graphics.FONT_SMALL, "Scorecard", CENTER);
        for (var i = 0; i < _game.scores.size(); i++) {
            dc.drawText(mid, 140 + i * 45, Graphics.FONT_XTINY,
                "Hole " + (i + 1) + ":  " + _game.scores[i], CENTER);
        }
        dc.drawText(mid, 295, Graphics.FONT_SMALL, "Total " + _game.totalScore(), CENTER);
        dc.drawText(mid, 345, Graphics.FONT_XTINY, "Best " + _game.best, CENTER);
        dc.drawText(mid, 395, Graphics.FONT_XTINY, "START: again", CENTER);
    }
}

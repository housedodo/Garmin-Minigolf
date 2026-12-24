import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Timer;
import Toybox.WatchUi;

class MinigolfView extends WatchUi.View {
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const GRASS = 0x23913F;
    private const GRASS_DARK = 0x1E823A;
    private const SHADOW = 0x125A28;
    private const WOOD_DARK = 0x7A4A1E;
    private const WOOD = 0xD29B55;
    private const STRIPE = 26;

    private var _game;
    private var _timer;
    private var _frame = 0;
    private var _stripes = [];
    private var _stripesFor = -1;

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
        _frame += 1;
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
        drawDecor(dc);
        drawCourse(dc);
        drawSplash(dc);
        drawBall(dc);
        drawHud(dc);
        drawConfetti(dc);
    }

    private function fill(dc, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    }

    private function drawDecor(dc) {
        var decor = _game.hole[:decor];
        for (var i = 0; i < decor.size(); i++) {
            var px = decor[i][0];
            var py = decor[i][1];
            if (decor[i][2] == 0) {
                fill(dc, 0x145A23);
                dc.fillCircle(px - 9, py + 3, 11);
                dc.fillCircle(px + 9, py + 4, 10);
                fill(dc, 0x1E7832);
                dc.fillCircle(px, py - 4, 13);
                fill(dc, 0x37A04B);
                dc.fillCircle(px - 4, py - 8, 4);
            } else {
                drawFlower(dc, px, py, 0xF5F5F5);
                drawFlower(dc, px + 17, py + 9, 0xFF78B4);
                drawFlower(dc, px - 4, py + 17, 0xF5F5F5);
            }
        }
    }

    private function drawFlower(dc, px, py, petals) {
        fill(dc, petals);
        dc.fillCircle(px - 4, py, 3);
        dc.fillCircle(px + 4, py, 3);
        dc.fillCircle(px, py - 4, 3);
        dc.fillCircle(px, py + 4, 3);
        fill(dc, 0xFFC81E);
        dc.fillCircle(px, py, 3);
    }

    // Every other mown band of the green, cut to the shape of the course.
    private function makeStripes(outline) {
        var bands = [];
        for (var top = 0; top < 454; top += STRIPE * 2) {
            var band = clip(clip(outline, top, false), top + STRIPE, true);
            if (band.size() > 2) {
                bands.add(band);
            }
        }
        return bands;
    }

    // Keeps the part of a polygon above (keepAbove) or below a horizontal line.
    private function clip(polygon, limit, keepAbove) {
        var out = [];
        var n = polygon.size();
        for (var i = 0; i < n; i++) {
            var a = polygon[i];
            var b = polygon[(i + 1) % n];
            var aIn = keepAbove ? a[1] <= limit : a[1] >= limit;
            var bIn = keepAbove ? b[1] <= limit : b[1] >= limit;
            if (aIn) {
                out.add(a);
            }
            if (aIn != bIn) {
                var t = (limit - a[1]).toFloat() / (b[1] - a[1]);
                out.add([a[0] + (b[0] - a[0]) * t, limit]);
            }
        }
        return out;
    }

    private function drawCourse(dc) {
        var hole = _game.hole;
        var outline = hole[:outline];

        fill(dc, GRASS);
        dc.fillPolygon(outline);
        if (_stripesFor != _game.holeIndex) {
            _stripes = makeStripes(outline);
            _stripesFor = _game.holeIndex;
        }
        fill(dc, GRASS_DARK);
        for (var i = 0; i < _stripes.size(); i++) {
            dc.fillPolygon(_stripes[i]);
        }

        drawSand(dc, hole[:sand]);
        drawWater(dc, hole[:water]);
        drawTee(dc, hole[:tee]);

        // Shadows first, so the walls stand above the grass.
        dc.setPenWidth(10);
        fill(dc, SHADOW);
        drawOutline(dc, outline, 4, 5);
        var blocks = hole[:blocks];
        for (var i = 0; i < blocks.size(); i++) {
            var p = blocks[i];
            var shadow = [];
            for (var j = 0; j < p.size(); j++) {
                shadow.add([p[j][0] + 6, p[j][1] + 8]);
            }
            fill(dc, SHADOW);
            dc.fillPolygon(shadow);
            fill(dc, WOOD);
            dc.fillPolygon(p);
            dc.setPenWidth(5);
            fill(dc, WOOD_DARK);
            drawOutline(dc, p, 0, 0);
        }
        drawWall(dc, outline);

        drawCup(dc, hole[:cup]);
        if (hole[:mill] != null) {
            drawMill(dc, hole[:mill]);
        }
    }

    private function drawWall(dc, polygon) {
        dc.setPenWidth(10);
        fill(dc, WOOD_DARK);
        drawOutline(dc, polygon, 0, 0);
        for (var i = 0; i < polygon.size(); i++) {
            dc.fillCircle(polygon[i][0], polygon[i][1], 5);
        }
        dc.setPenWidth(4);
        fill(dc, WOOD);
        drawOutline(dc, polygon, 0, 0);
        for (var i = 0; i < polygon.size(); i++) {
            dc.fillCircle(polygon[i][0], polygon[i][1], 6);
        }
    }

    private function drawSand(dc, rects) {
        for (var i = 0; i < rects.size(); i++) {
            var r = rects[i];
            fill(dc, 0xE6D28C);
            dc.fillRoundedRectangle(r[0], r[1], r[2] - r[0], r[3] - r[1], 12);
            fill(dc, 0xC3A55F);
            for (var k = 0; k < 14; k++) {
                dc.fillCircle(r[0] + 6 + (k * 17) % (r[2] - r[0] - 12),
                              r[1] + 6 + (k * 29) % (r[3] - r[1] - 12), 2);
            }
        }
    }

    private function drawWater(dc, rects) {
        var drift = (_frame / 3) % 12;
        dc.setPenWidth(3);
        for (var i = 0; i < rects.size(); i++) {
            var r = rects[i];
            fill(dc, 0x2878C8);
            dc.fillRectangle(r[0], r[1], r[2] - r[0], r[3] - r[1]);
            fill(dc, 0x8CD2FF);
            for (var row = 0; row < 3; row++) {
                var py = r[1] + 12 + row * 17;
                for (var px = r[0] + 4 + (drift + row * 7) % 12; px < r[2] - 12; px += 26) {
                    dc.drawLine(px, py, px + 5, py - 3);
                    dc.drawLine(px + 5, py - 3, px + 10, py);
                }
            }
        }
    }

    private function drawTee(dc, tee) {
        fill(dc, 0x14642D);
        dc.fillRoundedRectangle(tee[0] - 22, tee[1] - 14, 44, 28, 6);
        fill(dc, Graphics.COLOR_WHITE);
        dc.fillCircle(tee[0] - 16, tee[1], 3);
        dc.fillCircle(tee[0] + 16, tee[1], 3);
    }

    private function drawCup(dc, cup) {
        var px = cup[0];
        var py = cup[1];
        fill(dc, 0xB4DCB4);
        dc.fillCircle(px, py, _game.CUP_R + 3);
        fill(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(px, py, _game.CUP_R);
        dc.setPenWidth(3);
        fill(dc, Graphics.COLOR_WHITE);
        dc.drawLine(px, py, px, py - 34);
        var flap = (_frame / 6) % 2 == 0 ? 0 : 3;
        fill(dc, 0xE63232);
        dc.fillPolygon([[px + 1, py - 35], [px + 23, py - 28 + flap], [px + 1, py - 20]]);
        fill(dc, 0xFFC81E);
        dc.fillCircle(px, py - 36, 3);
    }

    private function drawMill(dc, mill) {
        var e = _game.millEnds();
        var cx = mill[0];
        var cy = mill[1];
        dc.setPenWidth(12);
        fill(dc, SHADOW);
        dc.drawLine(e[0] + 5, e[1] + 7, e[2] + 5, e[3] + 7);
        drawBlade(dc, cx, cy, e[0], e[1]);
        drawBlade(dc, cx, cy, e[2], e[3]);
        fill(dc, WOOD_DARK);
        dc.fillCircle(cx, cy, 12);
        fill(dc, 0xE63232);
        dc.fillCircle(cx, cy, 8);
        fill(dc, Graphics.COLOR_WHITE);
        dc.fillCircle(cx - 2, cy - 2, 3);
    }

    // A wooden arm with a striped sail, from the hub to one end.
    private function drawBlade(dc, cx, cy, ex, ey) {
        var dx = ex - cx;
        var dy = ey - cy;
        var length = Math.sqrt(dx * dx + dy * dy);
        var nx = -dy / length * 8;
        var ny = dx / length * 8;
        var sx = cx + dx * 0.3;
        var sy = cy + dy * 0.3;
        fill(dc, 0xF5F0E1);
        dc.fillPolygon([[sx + nx, sy + ny], [ex + nx, ey + ny], [ex - nx, ey - ny], [sx - nx, sy - ny]]);
        dc.setPenWidth(3);
        fill(dc, 0xE63232);
        for (var f = 0.5; f < 1.0; f += 0.25) {
            var px = cx + dx * f;
            var py = cy + dy * f;
            dc.drawLine(px + nx, py + ny, px - nx, py - ny);
        }
        dc.setPenWidth(5);
        fill(dc, WOOD);
        dc.drawLine(cx, cy, ex, ey);
    }

    private function drawSplash(dc) {
        if (_game.splashTicks == 0) {
            return;
        }
        var age = 16 - _game.splashTicks;
        dc.setPenWidth(3);
        fill(dc, 0xD2F0FF);
        dc.drawCircle(_game.splashX, _game.splashY, 6 + age * 2);
        dc.drawCircle(_game.splashX, _game.splashY, 2 + age);
        for (var k = 0; k < 6; k++) {
            var angle = k * 1.047;
            dc.fillCircle(_game.splashX + Math.cos(angle) * (10 + age * 2),
                          _game.splashY + Math.sin(angle) * (10 + age * 2), 3);
        }
    }

    private function drawConfetti(dc) {
        if (_game.cheerTicks == 0) {
            return;
        }
        var colors = [0xFFC81E, 0xFF78B4, 0x50C8FF, 0xF5F5F5, 0xE63232];
        var age = 40 - _game.cheerTicks;
        for (var k = 0; k < 30; k++) {
            fill(dc, colors[k % 5]);
            dc.fillRectangle(90 + (k * 67) % 275, 80 + (k * 41) % 90 + age * (4 + k % 3), 7, 7);
        }
    }

    private function drawOutline(dc, polygon, ox, oy) {
        var n = polygon.size();
        for (var i = 0; i < n; i++) {
            var a = polygon[i];
            var b = polygon[(i + 1) % n];
            dc.drawLine(a[0] + ox, a[1] + oy, b[0] + ox, b[1] + oy);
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
                dc.fillCircle(_game.x + cos * d, _game.y + sin * d, d < 60 ? 4 : 3);
            }
        }
        if (_game.state != Game.HOLED) {
            fill(dc, SHADOW);
            dc.fillCircle(_game.x + 3, _game.y + 4, _game.BALL_R);
            fill(dc, 0xD7DCE1);
            dc.fillCircle(_game.x, _game.y, _game.BALL_R);
            fill(dc, Graphics.COLOR_WHITE);
            dc.fillCircle(_game.x - 1, _game.y - 2, _game.BALL_R - 2);
        }
    }

    private function drawHud(dc) {
        var mid = dc.getWidth() / 2;

        fill(dc, Graphics.COLOR_WHITE);
        dc.drawText(mid, 48, Graphics.FONT_XTINY,
            "Hole " + (_game.holeIndex + 1) + "   Shots " + _game.strokes, CENTER);
        fill(dc, 0xFFC81E);
        dc.drawText(mid, 22, Graphics.FONT_XTINY, "Par " + _game.hole[:par], CENTER);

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
        var par = 0;
        for (var i = 0; i < Courses.COUNT; i++) {
            par += Courses.get(i)[:par];
        }
        fill(dc, 0xFFC81E);
        dc.drawText(mid, 60, Graphics.FONT_SMALL, "Scorecard", CENTER);
        // Holes 1-5 on the left, 6-9 on the right.
        fill(dc, Graphics.COLOR_WHITE);
        for (var i = 0; i < _game.scores.size(); i++) {
            dc.drawText(mid + (i < 5 ? -75 : 75), 112 + (i % 5) * 36, Graphics.FONT_XTINY,
                "Hole " + (i + 1) + ":  " + _game.scores[i], CENTER);
        }
        dc.drawText(mid, 312, Graphics.FONT_SMALL,
            "Total " + _game.totalScore() + "  (par " + par + ")", CENTER);
        dc.drawText(mid, 358, Graphics.FONT_XTINY, "Best " + _game.best, CENTER);
        dc.drawText(mid, 400, Graphics.FONT_XTINY, "START: again", CENTER);
    }
}

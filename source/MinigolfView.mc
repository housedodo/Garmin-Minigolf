import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Timer;
import Toybox.WatchUi;

class MinigolfView extends WatchUi.View {
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const GRASS = 0x2F8A45;
    private const GRASS_DARK = 0x2A813F;
    private const SHADOW = 0x17572A;
    private const ROUGH = 0x10260F;
    private const STONE = 0xA8A49A;
    private const STONE_DARK = 0x6D6A63;
    private const WOOD_DARK = 0x5C3A1C;
    private const WOOD = 0xA9743D;
    private const STRIPE = 22;

    private var _game;
    private var _timer;
    private var _frame = 0;
    // The parts of a hole that never move, painted once into a bitmap.
    private var _background = null;
    private var _paintedHole = -1;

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
        drawScene(dc);
        drawMoving(dc);
        drawSplash(dc);
        drawBall(dc);
        drawHud(dc);
        drawConfetti(dc);
    }

    private function fill(dc, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    }

    // Draws the still picture from the bitmap, painting it first if needed.
    // The system may throw the bitmap away, so it is checked every frame.
    private function drawScene(dc) {
        if (!(Graphics has :createBufferedBitmap)) {
            drawBackground(dc);
            return;
        }
        var bitmap = _background == null ? null : _background.get();
        if (bitmap == null || _paintedHole != _game.holeIndex) {
            if (bitmap == null) {
                _background = Graphics.createBufferedBitmap(
                    {:width => dc.getWidth(), :height => dc.getHeight()});
                bitmap = _background.get();
            }
            drawBackground(bitmap.getDc());
            _paintedHole = _game.holeIndex;
        }
        dc.drawBitmap(0, 0, bitmap);
    }

    private function drawBackground(dc) {
        var hole = _game.hole;
        var outline = hole[:outline];
        drawRough(dc);
        drawDecor(dc);

        // The edging's shadow on the rough.
        dc.setPenWidth(14);
        fill(dc, 0x061205);
        drawOutline(dc, outline, 6, 8);

        drawGrass(dc, outline);
        drawSand(dc, hole[:sand]);
        drawTee(dc, hole[:tee]);

        dc.setPenWidth(16);
        fill(dc, SHADOW);
        drawOutline(dc, outline, 3, 4);
        drawBlocks(dc, hole[:blocks]);
        drawEdging(dc, outline);
        drawCup(dc, hole[:cup]);
    }

    private function drawRough(dc) {
        fill(dc, ROUGH);
        dc.fillRectangle(0, 0, 454, 454);
        var colors = [0x163318, 0x1C3D1C, 0x0C1F0B];
        for (var i = 0; i < 270; i++) {
            fill(dc, colors[i % 3]);
            dc.fillRectangle((i * 197 + i * i * 3) % 454, (i * 89 + i * i * 7) % 454, 3, 4);
        }
    }

    private function drawDecor(dc) {
        var decor = _game.hole[:decor];
        for (var i = 0; i < decor.size(); i++) {
            var px = decor[i][0];
            var py = decor[i][1];
            if (decor[i][2] == 0) {
                fill(dc, 0x081807);
                dc.fillCircle(px + 4, py + 7, 14);
                fill(dc, 0x1B4A22);
                dc.fillCircle(px - 8, py + 2, 10);
                dc.fillCircle(px + 8, py + 3, 9);
                fill(dc, 0x26632D);
                dc.fillCircle(px, py - 3, 12);
                fill(dc, 0x3C8443);
                for (var k = 0; k < 7; k++) {
                    dc.fillCircle(px - 8 + (k * 11) % 17, py - 10 + (k * 7) % 13, 2);
                }
            } else {
                drawFlower(dc, px, py, 0xE8E4D8);
                drawFlower(dc, px + 14, py + 8, 0xE079A8);
                drawFlower(dc, px - 3, py + 14, 0xE8E4D8);
            }
        }
    }

    private function drawFlower(dc, px, py, petals) {
        fill(dc, petals);
        dc.fillCircle(px - 3, py, 2);
        dc.fillCircle(px + 3, py, 2);
        dc.fillCircle(px, py - 3, 2);
        dc.fillCircle(px, py + 3, 2);
        fill(dc, 0xFFC81E);
        dc.fillCircle(px, py, 2);
    }

    // The mown bands, then short blades scattered row by row inside the shape.
    private function drawGrass(dc, outline) {
        fill(dc, GRASS);
        dc.fillPolygon(outline);
        fill(dc, GRASS_DARK);
        var bands = makeStripes(outline);
        for (var i = 0; i < bands.size(); i++) {
            dc.fillPolygon(bands[i]);
        }

        var light = 0x3D9C53;
        var dark = 0x24703A;
        var n = 0;
        for (var row = 74; row < 414; row += 8) {
            var cuts = crossings(outline, row);
            for (var c = 0; c + 1 < cuts.size(); c += 2) {
                var from = cuts[c].toNumber() + 4;
                var to = cuts[c + 1].toNumber() - 4;
                for (var px = from + (row * 7) % 11; px < to; px += 13) {
                    n += 1;
                    fill(dc, n % 2 == 0 ? light : dark);
                    dc.fillRectangle(px, row + (n * 5) % 6, 2, 3);
                }
            }
        }
    }

    // Where a horizontal line crosses the outline, from left to right.
    private function crossings(polygon, row) {
        var cuts = [];
        var n = polygon.size();
        for (var i = 0; i < n; i++) {
            var a = polygon[i];
            var b = polygon[(i + 1) % n];
            if ((a[1] > row) != (b[1] > row)) {
                var cut = a[0] + (b[0] - a[0]) * (row - a[1]).toFloat() / (b[1] - a[1]);
                var at = 0;
                while (at < cuts.size() && cuts[at] < cut) {
                    at += 1;
                }
                cuts.add(cut);
                for (var j = cuts.size() - 1; j > at; j--) {
                    cuts[j] = cuts[j - 1];
                }
                cuts[at] = cut;
            }
        }
        return cuts;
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

    private function drawBlocks(dc, blocks) {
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
            // Grain on the straight planks.
            if (p[0][1] == p[1][1]) {
                dc.setPenWidth(1);
                fill(dc, 0x875726);
                for (var gy = p[0][1] + 5; gy < p[2][1] - 3; gy += 5) {
                    dc.drawLine(p[0][0] + 4, gy, p[1][0] - 4, gy);
                }
            }
            dc.setPenWidth(4);
            fill(dc, WOOD_DARK);
            drawOutline(dc, p, 0, 0);
        }
    }

    // Stone edging: a dark rim, a pale top and joints between the stones.
    private function drawEdging(dc, polygon) {
        var n = polygon.size();
        fill(dc, STONE_DARK);
        dc.setPenWidth(12);
        drawOutline(dc, polygon, 0, 0);
        for (var i = 0; i < n; i++) {
            dc.fillCircle(polygon[i][0], polygon[i][1], 6);
        }
        fill(dc, STONE);
        dc.setPenWidth(8);
        drawOutline(dc, polygon, 0, -1);
        for (var i = 0; i < n; i++) {
            dc.fillCircle(polygon[i][0], polygon[i][1] - 1, 5);
        }
        fill(dc, STONE_DARK);
        dc.setPenWidth(2);
        for (var i = 0; i < n; i++) {
            var a = polygon[i];
            var b = polygon[(i + 1) % n];
            var dx = b[0] - a[0];
            var dy = b[1] - a[1];
            var length = Math.sqrt(dx * dx + dy * dy);
            var nx = -dy / length * 5;
            var ny = dx / length * 5;
            for (var d = 22; d < length - 8; d += 24) {
                var px = a[0] + dx * d / length;
                var py = a[1] + dy * d / length;
                dc.drawLine(px + nx, py + ny, px - nx, py - ny);
            }
        }
    }

    private function drawSand(dc, rects) {
        for (var i = 0; i < rects.size(); i++) {
            var r = rects[i];
            var w = r[2] - r[0];
            var h = r[3] - r[1];
            fill(dc, 0xA89060);
            dc.fillRoundedRectangle(r[0], r[1], w, h, 12);
            fill(dc, 0xDCC88C);
            dc.fillRoundedRectangle(r[0] + 2, r[1] + 3, w - 4, h - 5, 10);
            for (var k = 0; k < 40; k++) {
                fill(dc, k % 2 == 0 ? 0xC2AB70 : 0xEEDDA8);
                dc.fillRectangle(r[0] + 4 + (k * 17 + k * k * 7) % (w - 10),
                                 r[1] + 4 + (k * 29 + k * k * 3) % (h - 10), 2, 2);
            }
        }
    }

    private function drawWater(dc, rects) {
        var drift = (_frame / 3) % 12;
        for (var i = 0; i < rects.size(); i++) {
            var r = rects[i];
            fill(dc, STONE_DARK);
            dc.fillRectangle(r[0], r[1] - 3, r[2] - r[0], r[3] - r[1] + 6);
            fill(dc, 0x1F5F96);
            dc.fillRectangle(r[0], r[1], r[2] - r[0], r[3] - r[1]);
            fill(dc, 0x2C77B4);
            dc.fillRectangle(r[0], r[1] + 8, r[2] - r[0], r[3] - r[1] - 8);
            fill(dc, 0x8CC8EC);
            dc.setPenWidth(2);
            for (var row = 0; row < 3; row++) {
                var py = r[1] + 14 + row * 16;
                for (var px = r[0] + 4 + (drift + row * 7) % 12; px < r[2] - 12; px += 26) {
                    dc.drawLine(px, py, px + 5, py - 2);
                    dc.drawLine(px + 5, py - 2, px + 10, py);
                }
            }
        }
    }

    private function drawTee(dc, tee) {
        fill(dc, 0x256F38);
        dc.fillCircle(tee[0], tee[1], 15);
        fill(dc, 0xE8E4D8);
        dc.fillCircle(tee[0] - 19, tee[1], 3);
        dc.fillCircle(tee[0] + 19, tee[1], 3);
    }

    private function drawCup(dc, cup) {
        var px = cup[0];
        var py = cup[1];
        fill(dc, 0x57A862);
        dc.fillCircle(px, py, _game.CUP_R + 3);
        fill(dc, 0xD9D9D2);
        dc.fillCircle(px, py, _game.CUP_R + 1);
        fill(dc, 0x23231F);
        dc.fillCircle(px, py, _game.CUP_R - 1);
        fill(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(px, py + 2, _game.CUP_R - 3);
    }

    private function drawMoving(dc) {
        var hole = _game.hole;
        drawWater(dc, hole[:water]);
        if (hole[:water].size() > 0) {
            // The pond's stone border overlaps the edging, so draw that again.
            drawEdging(dc, hole[:outline]);
        }
        drawFlag(dc, hole[:cup]);
        if (hole[:mill] != null) {
            drawMill(dc, hole[:mill]);
        }
    }

    private function drawFlag(dc, cup) {
        var px = cup[0];
        var py = cup[1];
        dc.setPenWidth(3);
        fill(dc, SHADOW);
        dc.drawLine(px + 3, py + 2, px + 26, py + 14);
        fill(dc, 0xE8E4D8);
        dc.drawLine(px, py, px, py - 35);
        var flap = (_frame / 6) % 2 == 0 ? 0 : 2;
        fill(dc, 0xD8342C);
        dc.fillPolygon([[px + 1, py - 36], [px + 13, py - 34],
                        [px + 23, py - 29 + flap], [px + 12, py - 25], [px + 1, py - 22]]);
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
        dc.fillCircle(cx, cy, 11);
        fill(dc, 0xD8342C);
        dc.fillCircle(cx, cy, 7);
        fill(dc, Graphics.COLOR_WHITE);
        dc.fillCircle(cx - 2, cy - 2, 2);
    }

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
            drawGolfBall(dc, _game.x, _game.y, _game.ballSize,
                _game.state != Game.CUP);
        }
    }

    private function drawGolfBall(dc, px, py, r, shadow) {
        if (shadow) {
            fill(dc, SHADOW);
            dc.fillCircle(px + 3, py + 4, r - 1);
        }
        fill(dc, 0xB9BFC4);
        dc.fillCircle(px, py, r);
        fill(dc, 0xE8ECEF);
        dc.fillCircle(px - 1, py - 1, r - 1);
        fill(dc, Graphics.COLOR_WHITE);
        dc.fillCircle(px - 2, py - 2, r * 0.5);
        if (r > 5) {
            fill(dc, 0xC5CBD0);
            dc.fillCircle(px + 3, py + 1, 1);
            dc.fillCircle(px, py + 4, 1);
            dc.fillCircle(px + 4, py - 2, 1);
            dc.fillCircle(px - 3, py + 2, 1);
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

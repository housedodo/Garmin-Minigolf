// Rules and physics. All distances are pixels, all speeds pixels per tick (50 ms).
import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;

class Game {
    enum { AIM, POWER, ROLLING, HOLED, SCORECARD, CUP }

    const BALL_R = 8.0;
    const CUP_R = 13.0;
    const SINK_SPEED = 11.0;    // fastest a dead-centre ball can drop
    const LIP_SPEED = 4.5;      // this much faster still catches the rim
    const RIM_TURN = 0.42;      // radians per tick round the rim
    const SINK_TICKS = 8;
    const MIN_SPEED = 3.0;
    const MAX_SPEED = 24.0;
    const MAX_STROKES = 8;
    const AIM_STEP = 0.0524;    // 3 degrees
    const MILL_TURN = 0.06;     // radians per tick

    var state;
    var holeIndex;
    var hole;
    var strokes;
    var scores;
    var best;
    var x;
    var y;
    var vx;
    var vy;
    var aim;
    var power;
    var millAngle;
    var splashTicks = 0;    // ripples where the ball went in the water
    var splashX;
    var splashY;
    var cheerTicks = 0;     // confetti after a good hole
    var ballSize = 8.0;     // drawn radius, shrinks as the ball drops

    // The ball on the rim or falling in.
    private var _rimAngle;
    private var _rimRadius;
    private var _rimTurn;
    private var _rimLeft = 0.0;
    private var _rimSpeed;
    private var _drops = false;
    private var _sinkLeft = 0;
    private var _passedCup = false;   // don't catch the same pass twice

    private var _powerDir;
    private var _shotX;
    private var _shotY;

    function initialize() {
        best = Application.Storage.getValue("best9");
        var saved = Application.Storage.getValue("round");
        if (saved == null) {
            restart();
        } else {
            resume(saved);
        }
    }

    function restart() {
        scores = [];
        loadHole(0);
    }

    // The round in progress: [hole, scores, shots on this hole, ball x, ball y].
    private function resume(saved) {
        scores = saved[1];
        loadHole(saved[0]);
        strokes = saved[2];
        x = saved[3];
        y = saved[4];
        if (strokes >= MAX_STROKES) {
            finishHole();   // quit while the last allowed shot was rolling
        } else {
            rest();
        }
    }

    private function save(index, shots, ballX, ballY) {
        Application.Storage.setValue("round", [index, scores, shots, ballX, ballY]);
    }

    function loadHole(index) {
        holeIndex = index;
        hole = Courses.get(index);
        strokes = 0;
        millAngle = 0.0;
        splashTicks = 0;
        cheerTicks = 0;
        ballSize = BALL_R;
        _passedCup = false;
        x = hole[:tee][0].toFloat();
        y = hole[:tee][1].toFloat();
        rest();
    }

    // The ball is still: aim at the cup and wait for the next shot.
    private function rest() {
        vx = 0.0;
        vy = 0.0;
        power = 0.0;
        _powerDir = 1;
        aim = Math.atan2(hole[:cup][1] - y, hole[:cup][0] - x);
        // Some holes set their own direction for the first shot.
        if (strokes == 0 && hole.hasKey(:aim)) {
            aim = hole[:aim];
        }
        state = AIM;
        save(holeIndex, strokes, x, y);
    }

    function turnAim(direction) {
        if (state == AIM) {
            aim += direction * AIM_STEP;
        }
    }

    // START button: begin the power meter, then shoot, then move on.
    function press() {
        if (state == AIM) {
            power = 0.0;
            _powerDir = 1;
            state = POWER;
        } else if (state == POWER) {
            shoot();
        } else if (state == HOLED) {
            nextHole();
        } else if (state == SCORECARD) {
            restart();
        }
    }

    function shoot() {
        var speed = MIN_SPEED + power * (MAX_SPEED - MIN_SPEED);
        vx = speed * Math.cos(aim);
        vy = speed * Math.sin(aim);
        _shotX = x;
        _shotY = y;
        _passedCup = false;
        strokes += 1;
        state = ROLLING;
        // Quitting while the ball rolls still counts the shot.
        save(holeIndex, strokes, _shotX, _shotY);
    }

    function cancelPower() {
        if (state == POWER) {
            power = 0.0;
            state = AIM;
        }
    }

    private function nextHole() {
        if (holeIndex + 1 < Courses.COUNT) {
            loadHole(holeIndex + 1);
            return;
        }
        state = SCORECARD;
    }

    function totalScore() {
        var total = 0;
        for (var i = 0; i < scores.size(); i++) {
            total += scores[i];
        }
        return total;
    }

    private function finishHole() {
        scores.add(strokes);
        state = HOLED;
        cheerTicks = strokes <= hole[:par] ? 40 : 0;

        if (holeIndex + 1 < Courses.COUNT) {
            var tee = Courses.get(holeIndex + 1)[:tee];
            save(holeIndex + 1, 0, tee[0].toFloat(), tee[1].toFloat());
            return;
        }
        // The round is over: keep the best score and forget the saved round.
        var total = totalScore();
        if (best == null || total < best) {
            best = total;
            Application.Storage.setValue("best9", best);
        }
        Application.Storage.deleteValue("round");
    }

    function tick() {
        if (splashTicks > 0) {
            splashTicks -= 1;
        }
        if (cheerTicks > 0) {
            cheerTicks -= 1;
        }
        if (hole[:mill] != null) {
            millAngle += MILL_TURN;
            if (millAngle > 2 * Math.PI) {
                millAngle -= 2 * Math.PI;
            }
        }

        if (state == POWER) {
            power += _powerDir * 0.04;
            if (power >= 1.0) {
                power = 1.0;
                _powerDir = -1;
            } else if (power <= 0.0) {
                power = 0.0;
                _powerDir = 1;
            }
        } else if (state == ROLLING) {
            roll();
        } else if (state == CUP) {
            cupTick();
        }

        // The blade can knock a resting ball away. That costs no stroke.
        if ((state == AIM || state == POWER) && hitMill()) {
            _shotX = hole[:tee][0].toFloat();
            _shotY = hole[:tee][1].toFloat();
            state = ROLLING;
        }
    }

    private function roll() {
        // Small steps, so a fast ball cannot pass through a wall.
        var steps = (Math.sqrt(vx * vx + vy * vy) / 4.0).toNumber() + 1;
        for (var i = 0; i < steps; i++) {
            x += vx / steps;
            y += vy / steps;
            bounceOff(hole[:outline]);
            var blocks = hole[:blocks];
            for (var b = 0; b < blocks.size(); b++) {
                bounceOff(blocks[b]);
            }
            hitMill();
            if (checkCup()) {
                return;
            }
            if (inAny(hole[:water])) {
                splash();
                return;
            }
        }

        var speed = Math.sqrt(vx * vx + vy * vy);
        var slowed = inAny(hole[:sand]) ? speed * 0.82 - 0.3 : speed * 0.97 - 0.1;
        if (slowed < 0.2) {
            if (strokes >= MAX_STROKES) {
                finishHole();
            } else {
                rest();
            }
            return;
        }
        vx *= slowed / speed;
        vy *= slowed / speed;
    }

    // Called as the ball rolls. Depending on its speed and how centrally it
    // arrives, it drops, curls round the rim and drops, lips out, or skips over.
    private function checkCup() {
        var dx = x - hole[:cup][0];
        var dy = y - hole[:cup][1];
        var d2 = dx * dx + dy * dy;
        if (d2 >= CUP_R * CUP_R) {
            if (d2 > (CUP_R + 3) * (CUP_R + 3)) {
                _passedCup = false;
            }
            return false;
        }
        if (_passedCup) {
            return false;
        }

        var speed = Math.sqrt(vx * vx + vy * vy);
        var cross = dx * vy - dy * vx;
        // How far from the centre of the cup the ball's line passes.
        var miss = speed > 0.001 ? cross.abs() / speed : 0.0;
        var limit = SINK_SPEED - miss * 0.5;

        if (speed <= limit) {
            _drops = true;
            _rimLeft = miss < 5 ? 0.0 : 1.5 + (miss - 5) * 0.45;
        } else if (speed <= limit + LIP_SPEED && miss >= 3) {
            _drops = false;
            _rimLeft = 1.2 + (limit + LIP_SPEED - speed) * 0.5;
        } else {
            // Too fast: it hops across and loses a little pace.
            _passedCup = true;
            vx *= 0.9;
            vy *= 0.9;
            return false;
        }
        _rimSpeed = speed;
        _rimTurn = cross >= 0 ? RIM_TURN : -RIM_TURN;
        _rimAngle = Math.atan2(dy, dx);
        _rimRadius = Math.sqrt(d2);
        _sinkLeft = SINK_TICKS;
        state = CUP;
        return true;
    }

    private function cupTick() {
        var cupX = hole[:cup][0];
        var cupY = hole[:cup][1];

        if (_rimLeft > 0) {
            _rimLeft -= RIM_TURN;
            _rimAngle += _rimTurn;
            if (_drops) {
                _rimRadius -= (_rimRadius - 7) * 0.2;
            } else {
                _rimRadius += (CUP_R - _rimRadius) * 0.5;
            }
            x = cupX + Math.cos(_rimAngle) * _rimRadius;
            y = cupY + Math.sin(_rimAngle) * _rimRadius;
            if (_rimLeft <= 0 && !_drops) {
                lipOut(cupX, cupY);
            }
            return;
        }

        x += (cupX - x) * 0.4;
        y += (cupY - y) * 0.4;
        ballSize -= 0.6;
        _sinkLeft -= 1;
        if (_sinkLeft <= 0) {
            x = cupX.toFloat();
            y = cupY.toFloat();
            ballSize = BALL_R;
            finishHole();
        }
    }

    // Off the rim again, along it and slightly outwards.
    private function lipOut(cupX, cupY) {
        var speed = _rimSpeed * 0.4;
        if (speed > 6.0) {
            speed = 6.0;
        } else if (speed < 2.5) {
            speed = 2.5;
        }
        var heading = _rimAngle + (_rimTurn > 0 ? 1.2 : -1.2);
        x = cupX + Math.cos(_rimAngle) * (CUP_R + 1);
        y = cupY + Math.sin(_rimAngle) * (CUP_R + 1);
        vx = speed * Math.cos(heading);
        vy = speed * Math.sin(heading);
        _passedCup = true;
        state = ROLLING;
    }

    // Water: one penalty stroke, and play again from where the shot was taken.
    private function splash() {
        splashX = x;
        splashY = y;
        splashTicks = 16;
        x = _shotX;
        y = _shotY;
        strokes += 1;
        if (strokes >= MAX_STROKES) {
            strokes = MAX_STROKES;
            finishHole();
        } else {
            rest();
        }
    }

    private function inAny(rects) {
        for (var i = 0; i < rects.size(); i++) {
            var r = rects[i];
            if (x >= r[0] && x <= r[2] && y >= r[1] && y <= r[3]) {
                return true;
            }
        }
        return false;
    }

    private function bounceOff(polygon) {
        var n = polygon.size();
        for (var i = 0; i < n; i++) {
            var a = polygon[i];
            var b = polygon[(i + 1) % n];
            bounceSegment(a[0], a[1], b[0], b[1], 0.8);
        }
    }

    function millEnds() {
        var mill = hole[:mill];
        var dx = mill[2] * Math.cos(millAngle);
        var dy = mill[2] * Math.sin(millAngle);
        return [mill[0] - dx, mill[1] - dy, mill[0] + dx, mill[1] + dy];
    }

    private function hitMill() {
        if (hole[:mill] == null) {
            return false;
        }
        var e = millEnds();
        if (!bounceSegment(e[0], e[1], e[2], e[3], 0.8)) {
            return false;
        }
        // Add the blade's own movement where it touches the ball.
        var mill = hole[:mill];
        vx += -(y - mill[1]) * MILL_TURN * 0.5;
        vy += (x - mill[0]) * MILL_TURN * 0.5;
        return true;
    }

    // Pushes the ball out of a wall and reflects its speed. True if it touched.
    private function bounceSegment(ax, ay, bx, by, bounce) {
        var sx = (bx - ax).toFloat();
        var sy = (by - ay).toFloat();
        var t = ((x - ax) * sx + (y - ay) * sy) / (sx * sx + sy * sy);
        if (t < 0.0) {
            t = 0.0;
        } else if (t > 1.0) {
            t = 1.0;
        }
        var nx = x - (ax + t * sx);
        var ny = y - (ay + t * sy);
        var d = Math.sqrt(nx * nx + ny * ny);
        if (d >= BALL_R || d < 0.001) {
            return false;
        }
        nx /= d;
        ny /= d;
        x += nx * (BALL_R - d);
        y += ny * (BALL_R - d);
        var along = vx * nx + vy * ny;
        if (along < 0) {
            vx -= (1 + bounce) * along * nx;
            vy -= (1 + bounce) * along * ny;
        }
        return true;
    }
}

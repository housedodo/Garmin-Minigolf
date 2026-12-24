// Hole layouts, in pixels on the Forerunner 965's 454 x 454 round screen.
// outline: the outer wall, a closed polygon.  blocks: closed polygons inside it.
// sand, water: rectangles [left, top, right, bottom].
// mill: [centre x, centre y, half length] of a turning blade, or null.
// decor: [x, y, kind] scenery outside the walls; 0 is a bush, 1 is flowers.
module Courses {
    const COUNT = 3;

    function get(index) {
        if (index == 0) {
            return {
                :par => 2,
                :tee => [227, 365],
                :cup => [227, 120],
                :outline => [[147, 75], [307, 75], [307, 405], [147, 405]],
                :blocks => [[[190, 225], [264, 225], [264, 250], [190, 250]]],
                :sand => [],
                :water => [],
                :mill => null,
                :decor => [[100, 150, 0], [85, 255, 1], [110, 340, 0], [355, 130, 1], [370, 255, 0], [345, 345, 1]]
            };
        }
        if (index == 1) {
            return {
                :par => 3,
                :tee => [305, 350],
                :cup => [150, 180],
                :outline => [[110, 130], [305, 130], [355, 180], [355, 390],
                             [255, 390], [255, 230], [110, 230]],
                :blocks => [],
                :sand => [[185, 131, 230, 178]],
                :water => [],
                :mill => null,
                :decor => [[120, 290, 0], [175, 340, 1], [140, 380, 0], [200, 280, 1], [85, 255, 1], [400, 180, 1], [398, 300, 0], [230, 100, 1]]
            };
        }
        return {
            :par => 3,
            :tee => [227, 370],
            :cup => [227, 118],
            :outline => [[130, 70], [324, 70], [324, 410], [130, 410]],
            :blocks => [],
            :sand => [],
            :water => [[131, 235, 200, 290], [254, 235, 323, 290]],
            :mill => [227, 180, 46],
            :decor => [[90, 140, 0], [80, 250, 1], [95, 340, 0], [365, 150, 1], [375, 260, 0], [355, 345, 1]]
        };
    }
}

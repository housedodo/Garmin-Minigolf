// Hole layouts, in pixels on the Forerunner 965's 454 x 454 round screen.
// outline: the outer wall, a closed polygon.  blocks: closed polygons inside it.
// sand, water: rectangles [left, top, right, bottom].
// mill: [centre x, centre y, half length] of a turning blade, or null.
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
                :mill => null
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
                :mill => null
            };
        }
        return {
            :par => 3,
            :tee => [227, 370],
            :cup => [227, 105],
            :outline => [[130, 70], [324, 70], [324, 410], [130, 410]],
            :blocks => [],
            :sand => [],
            :water => [[131, 235, 200, 290], [254, 235, 323, 290]],
            :mill => [227, 170, 46]
        };
    }
}

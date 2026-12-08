package main

import "core:fmt"
import "core:time"

input_file :: #load("input_day7.txt", string)

/// Advent of code - Day 7
///
/// Part 1 - TODO
/// Part 2 - TODO
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

run :: proc(data: string) -> (int, int) {
    return 0, 0
}

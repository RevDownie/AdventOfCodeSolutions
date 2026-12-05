package main

import "core:fmt"
import "core:log"
import "core:time"

input_file :: #load("input_day1.txt", string)

/// Advent of code - Day 1
///
/// Part 1 - TODO
/// Part 2 - TODO
///
main :: proc() {
    context.logger = log.create_console_logger()
    defer log.destroy_console_logger(context.logger)

    start_time := time.now()
    result_1 := part1(input_file)
    result_2 := part2(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

part1 :: proc(data: string) -> int {
    log.debug("Part 1")
    return 0
}

part2 :: proc(data: string) -> int {
    log.debug("Part 2")
    return 0
}

package main

import "core:fmt"
import "core:time"

input_file :: #load("input_day3.txt", string)

/// Advent of code - Day 3
///
/// Part 1 - Count the squares that have a # in each of their four corners (axis aligned, any size)
/// Part 2 - TODO
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

MAX_WIDTH :: 512

run :: proc(data: string) -> (int, int) {
    // Assumes a rectangular grid where every row, including the last, is followed by a single '\n'.
    // The '\n' acts as padding so a lookup just past the right edge never matches a '#'
    grid := transmute([]u8)data
    width := 0
    for grid[width] != '\n' {
        width += 1
    }
    stride := width + 1
    rows := len(grid) / stride

    squares := 0
    for r in 0 ..< rows {
        // Columns of every '#' in this row
        cols: [MAX_WIDTH]int
        count := 0
        for c in 0 ..< width {
            if grid[r * stride + c] == '#' {
                cols[count] = c
                count += 1
            }
        }

        // Every pair of '#' on this row is the top edge of a potential square. The side length is the distance
        // between them so we only need to check the two bottom corners
        for i in 0 ..< count {
            for j in i + 1 ..< count {
                side := cols[j] - cols[i]
                if r + side >= rows {
                    break
                }
                bottom := (r + side) * stride
                if grid[bottom + cols[i]] == '#' && grid[bottom + cols[j]] == '#' {
                    squares += 1
                }
            }
        }
    }

    return squares, 0
}

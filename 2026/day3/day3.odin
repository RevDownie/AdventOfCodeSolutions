package main

import "core:fmt"
import "core:time"

// Build with -define:TEST=true to run the example from the puzzle instead of the real input
TEST :: #config(TEST, false)

when TEST {
    input_file :: #load("test_day3.txt", string)
} else {
    input_file :: #load("input_day3.txt", string)
}

/// Advent of code - Day 3
///
/// Part 1 - Count the squares that have a # in each of their four corners (axis aligned, any size)
/// Part 2 - As part 1 but the squares can also be rotated (not axis aligned)
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

Grid :: struct {
    cells:  []u8,
    width:  int,
    stride: int,
    rows:   int,
}

// Every '#' in the grid in row major order (top to bottom, left to right)
Point :: [2]int

run :: proc(data: string) -> (int, int) {
    grid, points := parse(data)
    defer delete(points)

    return part1(grid, points[:]), part2(grid, points[:])
}

parse :: proc(data: string) -> (grid: Grid, points: [dynamic]Point) {
    // Assumes a rectangular grid where every row, including the last, is followed by a single '\n'.
    // The '\n' acts as padding so a lookup just past the right edge never matches a '#'
    grid.cells = transmute([]u8)data
    for grid.cells[grid.width] != '\n' {
        grid.width += 1
    }
    grid.stride = grid.width + 1
    grid.rows = len(grid.cells) / grid.stride

    for y in 0 ..< grid.rows {
        for x in 0 ..< grid.width {
            if grid.cells[y * grid.stride + x] == '#' {
                append(&points, Point{x, y})
            }
        }
    }
    return
}

is_set :: #force_inline proc(grid: Grid, x, y: int) -> bool {
    return grid.cells[y * grid.stride + x] == '#'
}

// Every pair of '#' on the same row is the top edge of a potential axis aligned square. The side length is the
// distance between them so we only need to check the two bottom corners
part1 :: proc(grid: Grid, points: []Point) -> int {
    squares := 0
    for p, i in points {
        for q in points[i + 1:] {
            if q.y != p.y {
                break
            }
            side := q.x - p.x
            if p.y + side >= grid.rows {
                break
            }
            if is_set(grid, p.x, p.y + side) && is_set(grid, q.x, p.y + side) {
                squares += 1
            }
        }
    }
    return squares
}

// Every square (rotated or not) has a unique topmost vertex p (leftmost if tied) and the next vertex clockwise
// is q = p + (dx, dy) with dx > 0 and dy >= 0. The other two vertices are then fixed by rotating that edge
// 90 degrees: r = q + (-dy, dx) and s = p + (-dy, dx). So each square is found exactly once from one pair
part2 :: proc(grid: Grid, points: []Point) -> int {
    squares := 0
    for p, i in points {
        for q in points[i + 1:] {
            dx := q.x - p.x
            dy := q.y - p.y
            if dx <= 0 {
                continue
            }

            // s is the left most of the two new vertices and r is the bottom most
            sx := p.x - dy
            ry := q.y + dx
            if sx < 0 || ry >= grid.rows {
                continue
            }
            if is_set(grid, sx, p.y + dx) && is_set(grid, q.x - dy, ry) {
                squares += 1
            }
        }
    }
    return squares
}

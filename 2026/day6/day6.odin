package main

import "core:fmt"
import "core:time"

// Build with -define:TEST=true to run the example from the puzzle instead of the real input
TEST :: #config(TEST, false)

when TEST {
    input_file :: #load("test_day6.txt", string)
    anchors :: [3][2]int{{11, 20}, {10, 22}, {12, 20}}
    query_light :: 7
} else {
    input_file :: #load("input_day6.txt", string)
    anchors :: [3][2]int{{47, 30}, {29, 59}, {56, 35}}
    query_light :: 2026
}

/// Advent of code - Day 6
///
/// Part 1 - The lights form a square grid described by wires between neighbouring lights. Find the light in the
///          exact middle of the grid
/// Part 2 - The grid has to be flipped and rotated so lights 1, 2 and 3 sit at given coordinates. Find where another
///          light ends up
///
///          Both parts start by straightening the grid. Take a corner and a corner on the same edge: a light at
///          (u, v) is u + v wires from the first and u + (side - 1 - v) from the second, which gives every light its
///          (u, v). Part 1 is then the light in the middle of that grid. For part 2 the orientation is one of the 8
///          ways to flip and rotate a square grid plus a shift, and exactly one of them puts lights 1, 2 and 3 where
///          they should be
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d,%d, ms: %f\n", result_1, result_2.x, result_2.y, time.duration_milliseconds(duration))
}

// Light ids are below this
MAX_ID :: 4095

// Every light has at most 4 wires on a square grid
Graph :: struct {
    neighbours: [MAX_ID + 1][4]u16,
    degree:     [MAX_ID + 1]u8,
}

// Where every light is in the grid, in an arbitrary orientation. Lights that don't exist have position (-1, -1)
Straightened :: struct {
    side:     int,
    position: [MAX_ID + 1][2]int,
}

run :: proc(data: string) -> (int, [2]int) {
    graph: Graph
    parse(data, &graph)

    grid: Straightened
    straighten(&graph, &grid)
    return middle_light(&grid), oriented_position(&grid, anchors, query_light)
}

// Assumes lines of the form "light-neighbour,neighbour,...", each followed by '\n'
parse :: proc(data: string, graph: ^Graph) {
    i := 0
    for i < len(data) {
        light: int
        light, i = read_number(data, i)
        i += 1 // '-'
        for {
            other: int
            other, i = read_number(data, i)
            link(graph, light, other)
            link(graph, other, light)
            if data[i] == '\n' {
                i += 1
                break
            }
            i += 1 // ','
        }
    }
}

read_number :: proc(data: string, start: int) -> (value, end: int) {
    end = start
    for data[end] >= '0' && data[end] <= '9' {
        value = value * 10 + int(data[end] - '0')
        end += 1
    }
    return
}

// A wire may be listed from either end, or both, so only count it the first time. The degree of a light is the
// number of different lights it has a wire to
link :: proc(graph: ^Graph, from, to: int) {
    for i in 0 ..< int(graph.degree[from]) {
        if int(graph.neighbours[from][i]) == to {
            return
        }
    }
    graph.neighbours[from][graph.degree[from]] = u16(to)
    graph.degree[from] += 1
}

// The light at the centre of the grid. Returns 0 if the grid is an even size as there is no single middle light
middle_light :: proc(grid: ^Straightened) -> int {
    if grid.side % 2 == 0 {
        return 0
    }
    middle := [2]int{(grid.side - 1) / 2, (grid.side - 1) / 2}
    for id in 1 ..= MAX_ID {
        if grid.position[id] == middle {
            return id
        }
    }
    return 0
}

// Distance in wires from the start light to every light
distances :: proc(graph: ^Graph, start: int, dist: ^[MAX_ID + 1]i16) {
    dist^ = -1
    queue: [MAX_ID + 1]u16
    head, tail := 0, 0
    dist[start] = 0
    queue[tail] = u16(start)
    tail += 1
    for head < tail {
        light := queue[head]
        head += 1
        for k in 0 ..< int(graph.degree[light]) {
            other := graph.neighbours[light][k]
            if dist[other] < 0 {
                dist[other] = dist[light] + 1
                queue[tail] = other
                tail += 1
            }
        }
    }
}

// Give every light its (row, column) in the grid from its distance to two adjacent corners
straighten :: proc(graph: ^Graph, grid: ^Straightened) {
    count := 0
    corner := 0
    for id in 1 ..= MAX_ID {
        if graph.degree[id] > 0 {
            count += 1
            if graph.degree[id] == 2 && corner == 0 {
                corner = id
            }
        }
    }
    side := 1
    for side * side < count {
        side += 1
    }
    grid.side = side

    // Take one corner as the origin and a corner a side away from it along the grid edge as the other, so a light at
    // (row, column) is row + column from the first and row + (side - 1 - column) from the second
    from_a, from_b: [MAX_ID + 1]i16
    distances(graph, corner, &from_a)
    corner_b := 0
    for id in 1 ..= MAX_ID {
        if graph.degree[id] == 2 && int(from_a[id]) == side - 1 {
            corner_b = id
            break
        }
    }
    distances(graph, corner_b, &from_b)

    for id in 1 ..= MAX_ID {
        if graph.degree[id] == 0 {
            grid.position[id] = {-1, -1}
            continue
        }
        a, b := int(from_a[id]), int(from_b[id])
        grid.position[id] = {(a + b - (side - 1)) / 2, (a - b + (side - 1)) / 2}
    }
}

// Coordinates of the query light once lights 1, 2 and 3 are at the anchor coordinates
oriented_position :: proc(grid: ^Straightened, anchors: [3][2]int, query: int) -> [2]int {
    p1 := grid.position[1]
    p2 := grid.position[2]
    p3 := grid.position[3]
    target := grid.position[query]

    // The 8 ways to flip and rotate: optionally swap the two axes, then optionally negate each
    for orientation in 0 ..< 8 {
        transform :: proc(v: [2]int, orientation: int) -> [2]int {
            r := orientation & 1 != 0 ? [2]int{v.y, v.x} : v
            if orientation & 2 != 0 {
                r.x = -r.x
            }
            if orientation & 4 != 0 {
                r.y = -r.y
            }
            return r
        }
        if transform(p2 - p1, orientation) == anchors[1] - anchors[0] &&
           transform(p3 - p1, orientation) == anchors[2] - anchors[0] {
            return anchors[0] + transform(target - p1, orientation)
        }
    }
    return {}
}

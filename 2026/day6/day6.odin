package main

import "core:fmt"
import "core:time"

input_file :: #load("input_day6.txt", string)

/// Advent of code - Day 6
///
/// Part 1 - The lights form a square grid described by wires between neighbouring lights. Find the light in the
///          exact middle of the grid
///
///          A light has 4 wires unless it is on the edge of the grid (3) or in a corner (2). So if we keep removing every
///          light that has fewer than 4 wires left, we peel the grid one outer ring at a time and the last light left is
///          the middle
/// Part 2 - TODO
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

// Light ids are below this
MAX_ID :: 4095

// Every light has at most 4 wires on a square grid
Graph :: struct {
    neighbours: [MAX_ID + 1][4]u16,
    degree:     [MAX_ID + 1]u8,
}

run :: proc(data: string) -> (int, int) {
    graph: Graph
    parse(data, &graph)
    return middle_light(&graph), 0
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

// Peel off every light with fewer than 4 wires left, one ring at a time, until one remains. Returns 0 if the grid is
// an even size as there is no single middle light
middle_light :: proc(graph: ^Graph) -> int {
    wires_left := graph.degree
    alive: [MAX_ID + 1]bool
    lights: [dynamic]u16
    defer delete(lights)
    for id in 1 ..= MAX_ID {
        if graph.degree[id] > 0 {
            append(&lights, u16(id))
            alive[id] = true
        }
    }

    ring: [dynamic]u16
    defer delete(ring)
    for len(lights) > 1 {
        clear(&ring)
        for light in lights {
            if wires_left[light] < 4 {
                append(&ring, light)
            }
        }
        if len(ring) == len(lights) {
            return 0
        }

        // Remove the whole ring at once, then every light next to it loses a wire
        for light in ring {
            alive[light] = false
        }
        for light in ring {
            for k in 0 ..< int(graph.degree[light]) {
                other := graph.neighbours[light][k]
                if alive[other] {
                    wires_left[other] -= 1
                }
            }
        }

        kept := 0
        for light in lights {
            if alive[light] {
                lights[kept] = light
                kept += 1
            }
        }
        resize(&lights, kept)
    }

    return int(lights[0])
}

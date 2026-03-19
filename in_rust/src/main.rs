use rayon::prelude::*;
use std::time::Instant;

/// Core recursive function using bitwise operations (Sequential inner loop)
fn solve(row: u32, ld: u32, rd: u32, done: u32) -> u32 {
    if row == done {
        return 1;
    }

    let mut count = 0;
    let mut pos = done & !(row | ld | rd);

    while pos != 0 {
        let p = pos & pos.wrapping_neg();
        pos -= p;
        count += solve(row | p, (ld | p) << 1, (rd | p) >> 1, done);
    }

    count
}

/// Solves the N-Queens problem using parallel processing and symmetry optimization
pub fn total_n_queens_rayon(n: u32) -> u32 {
    if n == 0 || n >= 32 {
        return 0;
    }

    let done: u32 = (1 << n) - 1;
    let half = n / 2;

    // 1. Parallelize the first half of the board.
    // We iterate from 0 to (N/2) - 1, representing the first half of the columns.
    // Rayon distributes these independent starting positions across your CPU cores.
    let half_count: u32 = (0..half)
        .into_par_iter()
        .map(|i| {
            let p = 1 << i;
            // Initialize the first row, left diagonal, and right diagonal
            solve(p, p << 1, p >> 1, done)
        })
        .sum();

    // 2. Multiply by 2 to account for the perfectly mirrored second half of the board.
    let mut total = half_count * 2;

    // 3. If N is odd, calculate the exact middle column. 
    // This cannot be mirrored, so we add it exactly once.
    if n % 2 != 0 {
        let p = 1 << half;
        total += solve(p, p << 1, p >> 1, done);
    }

    total
}

fn main() {
    let n = 17; // Try 16 or 17 to really see the multi-threading shine
    
    println!("Solving {}-Queens across {} threads...", n, rayon::current_num_threads());
    
    let start = Instant::now();
    let solutions = total_n_queens_rayon(n);
    let duration = start.elapsed();

    println!("Found {} solutions in {:?}", solutions, duration);
}

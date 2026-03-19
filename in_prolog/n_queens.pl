:- use_module(library(clpfd)).
:- use_module(library(thread)).

% 1. The Core Constraint Model (Unchanged)
core_n_queens(N, Qs) :-
    length(Qs, N),
    Qs ins 1..N,
    all_distinct(Qs),
    setup_diagonals(Qs, 1, D1s, D2s),
    all_distinct(D1s),
    all_distinct(D2s).

setup_diagonals([], _, [], []).
setup_diagonals([Q|Qs], I, [D1|D1s], [D2|D2s]) :-
    D1 #= Q - I,
    D2 #= Q + I,
    I1 is I + 1,
    setup_diagonals(Qs, I1, D1s, D2s).

% 2. The Worker Predicate
% This calculates the solutions for one highly specific first-column placement.
% Each thread will run its own isolated instance of this.
solve_for_column(N, C, Count) :-
    aggregate_all(count, (
        core_n_queens(N, Qs),
        Qs = [C|_],        % Pin the first queen to column C
        labeling([ff], Qs)
    ), Count).

% 3. The Parallel Search Coordinator
parallel_total_queens(N, TotalCount) :-
    Half is N // 2,
    
    % Create a list of the first half of the columns: [1, 2, ..., Half]
    numlist(1, Half, Columns),
    
    % PARALLEL MAP: Distribute the columns across available CPU cores.
    % Each core runs solve_for_column and returns its count to the Counts list.
    concurrent_maplist(solve_for_column(N), Columns, Counts),
    
    % Sum up the results from all threads
    sum_list(Counts, HalfCount),
    
    % Handle the middle column sequentially if N is odd
    ( N mod 2 =:= 1 ->
        Middle is Half + 1,
        solve_for_column(N, Middle, MiddleCount)
    ;   MiddleCount = 0
    ),
    
    TotalCount is (HalfCount * 2) + MiddleCount.

% 4. Benchmark Wrapper (Updated for Walltime)
benchmark_parallel(N) :-
    format('Solving ~d-Queens with Parallel Constraint Programming...~n', [N]),
    
    % Note: We switch from 'cputime' to 'walltime' here. 
    % cputime sums the time across all cores, making parallel code look slower!
    statistics(walltime, [T0|_]),
    
    parallel_total_queens(N, Count),
    
    statistics(walltime, [T1|_]),
    Time is (T1 - T0) / 1000.0,
    format('Found ~d solutions in ~f seconds real-world time.~n', [Count, Time]).

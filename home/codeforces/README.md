# Codeforces in Zed

1. In Brave, open a problem and click the **Competitive Companion** button (green plus).
2. Write the solution in the file that opens (it starts empty).
3. Test (`space c t`), then submit (`space c s`).
4. On the submit page, paste the code, choose **PyPy 3.10 (7.3.15, 64bit)** and submit. The verdict pops up.

## Keys (vim normal mode, in this folder)

| Keys        | Command     | What it does |
|-------------|-------------|--------------|
| `space c t` | `cf test`   | run all tests of the current file |
| `space c s` | `cf submit` | test, copy the code, open the submit page, watch for the verdict |
| `space c a` | `cf add`    | add your own test |
| `space c x` | `cf stress` | compare against a brute force on random inputs |
| `space c p` | `cf pick`   | open a random unsolved problem; asks for rating and tags |
|             | `cf handle` | show or save your Codeforces handle |

`ctrl-`` ` shows or hides the terminal panel.

## All commands

A solution can be given as `4a` or as a path. Without one, the most recently changed solution is used.

    cf -h                        list the commands
    cf <command> -h              options of one command

    cf test                      test the latest solution
    cf test 4a                   test a particular one
    cf test 4a --cpython         with Python 3.13.2 instead of PyPy

    cf submit 4a                 asks before going on if a test fails

    cf add 4a                    new empty test: tests/4a/c1.in and c1.out

    cf stress 4a                 500 random tests
    cf stress 4a -n 2000         or as many as you like

    cf pick                      asks for rating and tags
    cf pick 800                  by rating (steps of 100)
    cf pick 1200 dp greedy       problems that have both tags
    cf pick 1200 binary search   tags with spaces work as they are

    cf handle                    show the saved handle
    cf handle NAME               save it (for verdicts, and to skip solved problems)

## Tests

- Samples are `tests/<problem>/1.in` and `1.out`; your own are `c1.in`, `c1.out`, and so on.
- Fetching a problem again replaces the samples only. Your code and your own tests stay.
- Spacing is ignored, `YES`/`NO` may be in any case, and decimals may differ by about 0.000001.
- Leave a `.out` file empty to just see what your program prints.
- Anything printed to stderr is shown with the result.
- Interactive problems are not checked; run `.venv/bin/python 4a.py` in a terminal here and type the replies.
- A file you create yourself, such as `71a.py`, can be tested (add tests first) and submitted too.

## Stress testing

The first run opens two empty files for you to write:

- `stress/<problem>_gen.py` prints one random small input. `sys.argv[1]` is the run number; use it as the seed.
- `stress/<problem>_brute.py` is a slow but surely correct solution.

Then run it again from your solution. The first input where your answer differs, or your program crashes or times
out, is saved as your own test. This only works for problems with a single correct answer.

## Versions (same as the Codeforces language list)

- PyPy 3.10 (7.3.15): the default for tests; submit with this language. `.venv` here uses it too.
- Python 3.13.2: `cf test <problem> --cpython`, and the stress-test generator and brute force.

## Pieces

- tool: `~/.local/bin/cf`
- tasks: `.zed/tasks.json`; keys: `~/.config/zed/keymap.json`
- fetch listener: `cf-listen.socket` (systemd user unit; nothing runs until a problem is sent)
- verdict popup: after `cf submit`, waits up to 10 minutes for your submission to appear

# Codeforces

1. In Brave, open a problem and click the **Competitive Companion** button (green plus).
2. Write the solution in the file that opens (it starts empty).
3. In a terminal here (Zed's terminal panel is `ctrl-`` `), test with `cf test`, then submit with `cf submit`.
4. On the submit page, paste the code, choose **PyPy 3.10 (7.3.15, 64bit)** and submit. The verdict pops up.

## Commands

| Command     | What it does |
|-------------|--------------|
| `cf test`   | run all tests of the latest solution |
| `cf submit` | test, copy the code, open the submit page, watch for the verdict |
| `cf add`    | add your own test |
| `cf pick`   | open a random unsolved problem; asks for rating and tags |
| `cf handle` | show or save your Codeforces handle |

## All commands

A solution can be given as `4a` or as a path. Without one, the most recently changed solution is used.

    cf -h                        list the commands
    cf <command> -h              options of one command

    cf test                      test the latest solution
    cf test 4a                   test a particular one
    cf test 4a --cpython         with Python 3.13.2 instead of PyPy

    cf submit 4a                 asks before going on if a test fails

    cf add 4a                    new empty test: tests/4a/c1.in and c1.out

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

## Versions (same as the Codeforces language list)

- PyPy 3.10 (7.3.15): the default for tests; submit with this language. `.venv` here uses it too.
- Python 3.13.2: `cf test <problem> --cpython`.

## Pieces

- tool: `~/.local/bin/cf`
- fetch listener: `cf-listen.socket` (systemd user unit; nothing runs until a problem is sent)
- verdict popup: after `cf submit`, waits up to 10 minutes for your submission to appear

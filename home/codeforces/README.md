# Codeforces in Zed

1. In Brave, open a problem and click the **Competitive Companion** button (green plus).
2. Write the solution in the file that opens (it starts empty).
3. Test, then submit.

## Keys (vim normal mode, in this folder)

| Keys        | What it does |
|-------------|--------------|
| `space c t` | run all tests |
| `space c s` | test, copy the code, open the submit page |
| `space c a` | add your own test (`tests/<problem>/cN.in` and `.out`) |
| `space c x` | stress test against a brute force (`stress/`) |
| `space c p` | pick a random unsolved problem by rating |

`ctrl-`` ` shows or hides the terminal panel.

## Terminal

    cf handle NAME      once, for verdict popups and to skip solved problems
    cf pick 1200 dp     rating, then optional tag
    cf test 4a --cpython    # Python 3.13.2 instead of PyPy
    cf stress 4a -n 2000

## Versions (same as the Codeforces language list)

- PyPy 3.10 (7.3.15): the default for tests; submit with this language. `.venv` here uses it too.
- Python 3.13.2: `cf test <problem> --cpython`, and the stress-test helpers.

## Pieces

- tool: `~/.local/bin/cf`
- tasks: `.zed/tasks.json`; keys: `~/.config/zed/keymap.json`
- fetch listener: `cf-listen.socket` (systemd user unit; nothing runs until a problem is sent)

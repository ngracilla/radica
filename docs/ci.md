# Continuous integration (CI)

On each pull request, GitHub runs the dictionary script tests on its own computers. It takes seconds, and it has to pass before a pull request can merge into `main`. The workflow is [`.github/workflows/ci.yml`](../.github/workflows/ci.yml).

**GitHub does not build or test the app.** That happens on your Mac: your coding agent runs the build and unit tests before it merges, and you can run them yourself with the commands in [Setup and development](setup.md#build-and-test).

| Check | Where it runs |
| --- | --- |
| Dictionary script tests | GitHub, on every pull request |
| Build and unit tests | Your Mac |
| Dictionary check (`check-dictionary.py`) | Your Mac, after building the dictionary |
| Trying the app on the iPhone | From Xcode |

## Why the app is not built on GitHub

It was tried: the app job took about 7 minutes, and once waited another 5 for a GitHub computer to start. The same tests already run on the Mac before a merge, so the wait added little.

It is worth another look if other people start contributing, or if changes are merged without running the tests first.

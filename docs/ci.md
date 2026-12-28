# Continuous integration

GitHub Actions checks each pull request. The workflow is [`.github/workflows/ci.yml`](../.github/workflows/ci.yml).

## What runs

| Check | What it does | When it runs | Machine |
| --- | --- | --- | --- |
| Find what changed | Decides whether the app needs testing | Every pull request | Linux |
| Dictionary script tests | `python3 -m unittest discover -s scripts` | Every pull request | Linux |
| Build and unit tests | Builds the app and runs `RadicaTests` on an iPhone Simulator | When the pull request changes `Radica/` or `.github/workflows/` | macOS with Xcode |

A pull request that changes only documentation, OpenSpec files or settings shows **Build and unit tests** as skipped. That is expected, and GitHub counts a skipped job as passed.

The decision covers the whole pull request, not the latest push: once a pull request changes the app, every later push to it runs the tests again. If "Find what changed" fails, the tests run.

The checks run when a pull request is opened and on each push to it. A new push cancels the run before it. Nothing runs on `main` after a merge.

## What it does not check

- The UI tests.
- The dictionary itself. The file is not built in CI, so `scripts/check-dictionary.py` is still run by hand. The unit tests make their own small dictionary.
- Anything on a real iPhone, including signing.
- A Release build.

## How the app is built

| Setting | Why |
| --- | --- |
| `runs-on: xcode-27` | GitHub's macOS image with Xcode 27 |
| `DEVELOPER_DIR` | Selects Xcode 27.3, which is not the image's default |
| `IPHONEOS_DEPLOYMENT_TARGET=27.0` | The test target asks for iOS 27.3, and the image lists no 27.3 Simulator. 27.0 is what the app itself targets. The project file is unchanged. |
| `CODE_SIGNING_ALLOWED=NO` | A Simulator build needs no signing, and CI has no certificate |

Because of the lowered target, CI does not test on iOS 27.3.

## Reading a result

On the pull request, open the failed check to see its log. In a build log, search for `error:` for a compile failure, and for `✘` for a failed test.

The macOS job can wait several minutes for a machine before it starts. It is stopped after 45 minutes.

To run the same tests on your Mac, see [Build and test](setup.md#build-and-test).

## When to change the workflow

- **A new Xcode version:** change `DEVELOPER_DIR`, and `runs-on` for a new major version. The [runner images](https://github.com/actions/runner-images) list what each machine has.
- **The image gains an iOS 27.3 Simulator:** the deployment target override can be removed.
- **The app comes to depend on files outside `Radica/`:** add them to the pattern in "Find what changed", or their changes will not be tested.
- **A new action:** the repository allows only GitHub's own actions.

The workflow's token can only read the repository.

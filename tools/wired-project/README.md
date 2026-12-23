# External Wired projects

Use a separate Git repository for a Lua canvas app. The project owns its content,
web build and distro rules. Wired supplies the native runtime, SW3Z packaging
and release tooling. Install the [engine build prerequisites](../../BUILD.md)
and [font tools](../msdf/README.md). Use checkout paths without whitespace.

Create a top-level `Makefile` in the project.

```make
-include wired.local.mk
ifndef WIRED_ROOT
$(error Set WIRED_ROOT to your Wired checkout)
endif
include $(WIRED_ROOT)/tools/wired-project/project.mk
```

List the app and distribution IDs in `wired.json`. The first entry in each list
is the default unless you set `defaultApp` or `defaultDistro`.

```json
{"apps":["demo"],"distros":["demo-kit"],"defaultDistro":"demo-kit"}
```

Use [the example descriptor](../../apps/canvasprobe/app.json) with ID `demo`
as `apps/demo/app.json`. Put the script in `apps/demo/content/main.lua`.
Only the descriptor and content tree enter the native archive. Put optional
web packaging in `apps/demo/tools/web.sh`. Wired invokes it from the project
root with the absolute engine path exported as `WIRED_ROOT`.

Create `distros/demo-kit/Makefile` with the following declarations. Only include
trusted projects because distribution files run as Make code.

```make
demo-kit_APPS := demo
demo-kit_START := demo
```

Run from the project root. Pass `WIRED_ROOT` on the command line, export it
or define it with `?=` in an ignored `wired.local.mk`. Ignore `build/` at all
levels. Pin the engine checkout in CI before invoking Make.

```sh
make WIRED_ROOT="$HOME/projects/eser/q3now" package
```

| Target | Output or action |
| --- | --- |
| `package-app APP=demo` | Validate the archive under `build/apps/demo/` |
| `package DISTRO=demo-kit` | Assemble `distros/demo-kit/build/content/` |
| `build` | Compile Wired in the project build directory |
| `standalone`, `run` | Stage the selected app or launch it |
| `web` | Run the app web script |
| `stage`, `release` | Stage or archive the native distribution under its own build directory |
| `clean` | Remove the selected distro build and the shared project build |

Run `bash tests/external-project.sh` from the engine checkout for a minimal
temporary project that exercises this layout.

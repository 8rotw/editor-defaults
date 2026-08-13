# editor-defaults

Editor settings for indentation and whitespace, with per-language overrides kept in one
`.editorconfig` and a matching TOML profile file. The helper resolves a profile for a
file, prints single values, and checks existing files against the rules.

## Quick start

```sh
git clone https://github.com/8rotw/editor-defaults
cd editor-defaults
./bin/editor-defaults.sh list
```

## Commands

| Command | Arguments | Description |
| --- | --- | --- |
| `list` | none | print every language profile from `config/overrides.toml` |
| `get` | `<language> <key>` | print one value, for example `get python indent_size` |
| `check` | `<file>...` | report indentation that breaks the profile |
| `show` | none | print the resolved defaults for new files |

## Sample output

```text
$ ./bin/editor-defaults.sh get go indent_style
tab

$ ./bin/editor-defaults.sh check deploy/nginx.conf
deploy/nginx.conf:12: indent of 3 is not a multiple of 4
```

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | command finished, every checked file matched |
| 1 | a check failed or a key was not found |
| 2 | unknown command or missing argument |

## Profiles

`config/overrides.toml` carries the same numbers as `.editorconfig` so shell tooling
can read them without an EditorConfig parser. Edit both files together; the test suite
covers the languages it knows about.

## Tests

```sh
./tests/check.sh
```

The suite covers listing, lookups, a clean file, a misaligned file, and the
unknown-command exit code.

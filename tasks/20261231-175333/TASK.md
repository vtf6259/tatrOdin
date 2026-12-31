# Fix getTasks memory retention and regex capture leaks

- STATUS: OPEN
- PRIORITY: 100
- TAGS:

In `getTasks`, `defer delete(taskFile)` is inside the loop and Odin defers run at function exit, so every TASK.md buffer stays allocated until `getTasks` returns (memory grows with DB size). Also `_, valid := re.match(huidRe, item.name)` discards the returned Capture without `re.destroy_capture`, leaking two slices per directory in ./tasks.

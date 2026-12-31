# Support negative and out-of-range priorities in ls

- STATUS: OPEN
- PRIORITY: 100
- TAGS:

PRIORITY_PATTERN only matches `\d+`, so tasks with a negative priority (valid in the tatr TASK.md format) are skipped by `ls` with "[ERROR] Unable to get the priority". Accept `-?\d+` and check the `ok` result of `strconv.parse_int` instead of discarding it (out-of-range values currently yield a bogus priority).

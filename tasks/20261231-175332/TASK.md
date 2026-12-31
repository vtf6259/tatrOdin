# Parse TASK.md header and property block per format spec

- STATUS: OPEN
- PRIORITY: 100
- TAGS:

STATUS/PRIORITY/TITLE regexes match the first occurrence anywhere in TASK.md, but the format spec requires reading the title and the contiguous property block at the top, with the last value winning for duplicated properties. Currently duplicate STATUS/PRIORITY lines or a `# heading` / `- STATUS: CLOSED` in the description produce wrong status, priority, or title and can hide tasks from `ls`.

package tatr
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:slice"
import "core:time"
import re "core:text/regex"

exitCodes :: enum {
	ZERO = 0,
	FSERROR = 1,
	UNKNOWN_COMMAND = 2,
	NOT_ENOUGH_ARGUMENTS = 3,
	REGEX_ERROR = 4
}

exit :: proc(code: exitCodes) {
	os.exit(int(code));
}
DB_README :: "# tatr database\nThis is a task tracker database.\nIts format is './tasks/<YYYYMMDD-HHMMSS(-...)>/TASK.md'.\nYou can manually edit it but it is recommended to use a tool like [tatr](https://github.com/tsoding/tatr) or [tatrOdin](https://github.com/vtf6259/tatrOdin), which created this readme.";

TASK_TEMPLATE_STRING :: "# %s\n\n- STATUS: OPEN\n- PRIORITY: 100\n- TAGS:\n";
HUID_PATTERN :: `^[0-9]{8}-[0-9]{6}(-[a-zA-Z0-9-]*)?$`;
PRIORITY_PATTERN :: `(?:- PRIORITY: )(\d+)`;
STATUS_PATTERN :: `(?:- STATUS: )(OPEN|CLOSED)`;
TITLE_PATTERN :: `(?:# )([^\r\n]+)`;

Task :: struct {
	title: string,
	priority: int,
	state: bool,
	huid: string
}

taskLess :: proc(a, b: Task) -> bool {
	if a.priority != b.priority {
		return a.priority > b.priority
	}
	return a.title < b.title
}

getTasks :: proc(directory: string, showClosed: bool) -> []Task {
	items, err := os.read_directory_by_path(directory, 0, context.allocator);
	tasks: [dynamic]Task;

	if err != nil {
		fmt.println("[ERROR] Failed to get contents of:", directory, ",", err);
		exit(exitCodes.FSERROR);
	}
	defer os.file_info_slice_delete(items, context.allocator);

	huidRe, reErr := re.create(HUID_PATTERN);
	if reErr != nil { fmt.println("Failed to compile regex:", reErr); exit(exitCodes.REGEX_ERROR); }
	defer re.destroy_regex(huidRe);

	priorityRe, reErr2 := re.create(PRIORITY_PATTERN); // regex is not the best tool here but i do not want to deal with parsing a (even a very limited) subset of markdown and i want to only use the stdlib
	if reErr2 != nil { fmt.println("Failed to compile regex:", reErr2); exit(exitCodes.REGEX_ERROR); }
	defer re.destroy_regex(priorityRe);

	statusRe, reErr3 := re.create(STATUS_PATTERN);
	if reErr3 != nil { fmt.println("Failed to compile regex:", reErr3); exit(exitCodes.REGEX_ERROR); }
	defer re.destroy_regex(statusRe);

	titleRe, reErr4 := re.create(TITLE_PATTERN);
	if reErr4 != nil { fmt.println("Failed to compile regex:", reErr4); exit(exitCodes.REGEX_ERROR); }
	defer re.destroy_regex(titleRe);

	for item in items {
		if item.type == .Directory {
			_, valid := re.match(huidRe, item.name);
			if !valid {
				continue;
			}

			taskFile, readErr := os.read_entire_file(fmt.aprintf("%s/%s/TASK.md", directory, item.name), context.allocator);
			if readErr != nil {
				fmt.printf("[ERROR] %s is either corrupted or you do not have permission to read it: %v\n", item.name, readErr);
				continue; // do not exit since there are most likely going to be other tasks that are readable and we want to return those
			}
			defer delete(taskFile);

			taskMd := string(taskFile);

			captured, ok := re.match(statusRe, taskMd);
			if !ok { fmt.println("[ERROR] Unable to get the status from", item.name); continue; }
			status := captured.groups[len(captured.groups)-1] == "OPEN";
			re.destroy_capture(captured);
			if !status && !showClosed { continue; }
			captured, ok = re.match(priorityRe, taskMd);
			if !ok { fmt.println("[ERROR] Unable to get the priority from", item.name); continue; }
			priority, _ := strconv.parse_int(captured.groups[len(captured.groups)-1]);
			re.destroy_capture(captured);
			
			captured, ok = re.match(titleRe, taskMd);
			if !ok { fmt.println("[ERROR] Unable to get the title from", item.name); continue; }
			title := strings.clone(captured.groups[len(captured.groups)-1]);
			re.destroy_capture(captured);

			append(&tasks, Task{
				title    = title,
				priority = priority,
				state    = status,
				huid     = strings.clone(item.name),
			});
		}
	}
	slice.sort_by(tasks[:], taskLess);

	return tasks[:];
}

tasksCheck :: proc() {
	info, err := os.stat("./tasks", context.allocator);
	if err != nil || info.type != .Directory {
		fmt.println("[ERROR] There must be a directory at ./tasks and you must be able to access it. Please run the \"init\" subcommand");
		exit(exitCodes.FSERROR);
	}
}
// Needs to follow the tsoding/tatr format. It is documented at https://github.com/tsoding/tatr/blob/97855c909879ae5e77b170cb730fb34a18167dc1/README.md#huid
generateHuid :: proc(suffix: string) -> string {
	utc := time.now();
	day := time.day(utc);
	month := time.month(utc);
	year := time.year(utc);
	hours, minutes, seconds := time.clock_from_time(utc);
	if suffix != "" {
		return fmt.aprintf("%04d%02d%02d-%02d%02d%02d-%s", year, month, day, hours, minutes, seconds, suffix);
	}
	else {
		return fmt.aprintf("%04d%02d%02d-%02d%02d%02d", year,month,day,hours,minutes,seconds);
	}
}
usage :: proc() {
	fmt.printf ("%s <subcommand> [argument]: Local filesystem task tracker\n", os.args[0]);
	fmt.println("	- init                 : Initializes a task database in current directory.");
	fmt.println("	- new <title> [suffix] : Creates new task with the title specified.");
	fmt.println("	- ls [--show-closed]   : List tasks sorted alphabetically and priority descending.");
	fmt.println("	- toggle <id>          : TODO! Toggle task state from OPEN->CLOSED and CLOSED->OPEN.");
}

initDb :: proc() {
	info, err := os.stat("./tasks", context.allocator);
	if err == nil {
		fmt.println("[ERROR] A file or directory already exists at ./tasks");
		exit(exitCodes.FSERROR);
	}
	err = os.make_directory("./tasks");
	if err != nil {fmt.println("[ERROR] Unable to create tasks directory:", err); exit(exitCodes.FSERROR);}

	err = os.write_entire_file("./tasks/README.md", DB_README);
	if err != nil {fmt.println("[ERROR] Unable to create README:", err); exit(exitCodes.FSERROR);}
	
	fmt.println("Created new tasks database in ./tasks");
	exit(exitCodes.ZERO);
}
newTask :: proc(args: []string) {
	tasksCheck();

	huidRe, reErr := re.create(HUID_PATTERN)
	if reErr != nil {
		fmt.println("Failed to compile regex:", reErr)
		return
	}
	defer re.destroy_regex(huidRe)
	
	if len(args) < 3 {usage(); fmt.println("[ERROR] You must provide the title"); exit(exitCodes.NOT_ENOUGH_ARGUMENTS);}
	
	huid := generateHuid(args[3]) if len(args) >= 4 else generateHuid("");
	_, valid := re.match(huidRe, huid);
	if !valid {fmt.println("[ERROR] The generated HUID does not match the spec. The suffix may be invalid. The pattern is:", HUID_PATTERN); exit(exitCodes.FSERROR);}	
	err := os.make_directory(fmt.aprintf("./tasks/%s", huid));
	if err != nil {fmt.println("[ERROR] Unable to create task folder:", err); exit(exitCodes.FSERROR);}
	err = os.write_entire_file(fmt.aprintf("./tasks/%s/TASK.md", huid), fmt.aprintf(TASK_TEMPLATE_STRING, args[2]));
	if err != nil {fmt.println("[ERROR] Unable to create TASK.md:", err); exit(exitCodes.FSERROR);}
	fmt.printf("Created %s.\n", huid);
	exit(exitCodes.ZERO);
}

listTasks :: proc(args: []string) {
	tasksCheck();
	showClosed := len(args) >= 3 && args[2] == "--show-closed"
	tasks := getTasks("./tasks", showClosed);
	defer {
		for task in tasks {
			delete(task.title);
			delete(task.huid);
		}
		delete(tasks);
	}
	for task in tasks {
		state := "OPEN" if task.state else "CLOSED";
		fmt.printf("%s\t%s\t%d\t%s\n", task.huid, state, task.priority, task.title);
	}
}


	
main :: proc() {

	args := os.args;
	if len(args) < 2 {usage(); fmt.println("[ERROR] No arguments provided."); exit(exitCodes.NOT_ENOUGH_ARGUMENTS);}
	
	switch args[1] {
	case "init": initDb();
	case "new" : newTask(args);
	case "ls"  : listTasks(args);

	case: {usage(); fmt.println("Unknown subcommand", args[1]); exit(exitCodes.UNKNOWN_COMMAND)}
	}

// 	for item in tree {
// 		fmt.println(item);
// 	}
}

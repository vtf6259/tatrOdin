package tatr
import "core:fmt"
import "core:os"
import "core:time"
import "core:text/regex"

exitCodes :: enum {
	ZERO,
	EXIT_FSERROR,
	EXIT_UNKNOWN_COMMAND,
	EXIT_NOT_ENOUGH_ARGUMENTS
}
exit :: proc(code: exitCodes) {
	os.exit(int(code));
}
dbReadme :: "# tatr database\nThis is a task tracker database.\nIts format is './tasks/<YYYYMMDD-HHMMSS(-...)>/TASK.md'.\nYou can manually edit it but it is recommended to use a tool like [tatr](https://github.com/tsoding/tatr) or [tatrOdin](https://github.com/vtf6259/tatrOdin), which created this readme.";

TASKmdFmtString :: "# %s\n\n- STATUS: OPEN\n- PRIORITY: 100\n- TAGS:\n";

listTree :: proc(directory: string) -> []string {
	items, err := os.read_directory_by_path(directory, 0, context.allocator);
	result: [dynamic]string;

	if err != nil {;
		fmt.println("[ERROR] Failed to get contents of:", directory, ",", err);
		exit(exitCodes.EXIT_FSERROR);
	}
	defer os.file_info_slice_delete(items, context.allocator);

	for item in items {
		if item.type == .Directory {
			fmt.println("[TRACE] Recursing in: ", item.fullpath);
			nestedItems := listTree(item.fullpath);
			append(&result, ..nestedItems);
		} else {
			fmt.println("[TRACE] Got: ",item.fullpath);
			append(&result, item.fullpath);
		}
	}

	return result[:];
}

tasksCheck :: proc() {
	info, err := os.stat("./tasks", context.allocator);
	if err != nil || info.type != .Directory {
		fmt.println("[ERROR] There must be a directory at ./tasks and you must be able to access it. Please run the \"init\" subcommand");
		exit(exitCodes.EXIT_FSERROR);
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
	fmt.println("	- init: Initializes a task database in current directory.");
	fmt.println("	- new <title> [suffix]: Creates new task with the title specified.");
	fmt.println("	- toggle <id>: TODO! Toggle task state from OPEN->CLOSED and CLOSED->OPEN.");
	fmt.println("	- ls: TODO! List tasks sorted alphabetically and priority descending.");
}

initDb :: proc() {
	info, err := os.stat("./tasks", context.allocator);
	if err == nil {
		fmt.println("[ERROR] A file or directory already exists at ./tasks");
		exit(exitCodes.EXIT_FSERROR);
	}
	err = os.make_directory("./tasks");
	if err != nil {fmt.println("[ERROR] Unable to create tasks directory:", err); exit(exitCodes.EXIT_FSERROR);}

	err = os.write_entire_file("./tasks/README.md", dbReadme);
	if err != nil {fmt.println("[ERROR] Unable to create README:", err); exit(exitCodes.EXIT_FSERROR);}
	
	fmt.println("Created new tasks database in ./tasks");
	exit(exitCodes.ZERO);
}
newTask :: proc(args: []string) {
	tasksCheck();

	huidPattern := `^[0-9]{8}-[0-9]{6}(-[a-zA-Z0-9-]*)?$`

	huidRe, reErr := regex.create(huidPattern)
	if reErr != nil {
		fmt.println("Failed to compile regex:", reErr)
		return
	}
	defer regex.destroy_regex(huidRe)
	
	if len(args) < 3 {usage(); fmt.println("[ERROR] You must provide the title"); exit(exitCodes.EXIT_NOT_ENOUGH_ARGUMENTS);}
	
	huid := generateHuid(args[3]) if len(args) >= 4 else generateHuid("");
	_, valid := regex.match(huidRe, huid);
	if !valid {fmt.println("[ERROR] The generated HUID does not match the spec. The suffix may be invalid. The pattern is:", huidPattern); exit(exitCodes.EXIT_FSERROR);}	
	err := os.make_directory(fmt.aprintf("./tasks/%s", huid));
	if err != nil {fmt.println("[ERROR] Unable to create task folder:", err); exit(exitCodes.EXIT_FSERROR);}
	err = os.write_entire_file(fmt.aprintf("./tasks/%s/TASK.md", huid), fmt.aprintf(TASKmdFmtString, args[2]));
	if err != nil {fmt.println("[ERROR] Unable to create TASK.md:", err); exit(exitCodes.EXIT_FSERROR);}
	fmt.printf("Created %s.\n", huid);
	exit(exitCodes.ZERO);
}
main :: proc() {

	args := os.args;
	if len(args) < 2 {usage(); fmt.println("[ERROR] No arguments provided."); exit(exitCodes.EXIT_NOT_ENOUGH_ARGUMENTS);}
	
	switch args[1] {
	case "init": initDb();
	case "new" : newTask(args);

	case: {usage(); fmt.println("Unknown subcommand", args[1]); exit(exitCodes.EXIT_UNKNOWN_COMMAND)}
	}

// 	for item in tree {
// 		fmt.println(item);
// 	}
}

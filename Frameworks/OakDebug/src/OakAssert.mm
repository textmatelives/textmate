#import "OakDebug.h"
#import <oak/oak.h>
#import <oak/compat.h>
#import <text/format.h>
#import "OakExpectedException.h"

@interface OakExceptionHandlerDelegate : NSObject { }
@end

static BOOL IsAppKitMenuAccessibilityCompatibilityException (NSException* exception)
{
	/*
	 * On macOS 26.6.2, -[NSMenu accessibilityPerformShowMenu] still dispatches
	 * through the deprecated accessibilityPerformAction: API. AppKit's NSMenu
	 * implementation forwards that selector to NSObject, which no longer
	 * implements it, and the accessibility entry point catches the resulting
	 * exception. NSExceptionHandler observes the exception before AppKit catches
	 * it, though, so treating every observed exception as fatal makes menu
	 * inspection by accessibility clients such as KeyCue abort TextMate.
	 */
	return [exception.name isEqualToString:NSInvalidArgumentException] &&
	       [exception.reason hasPrefix:@"-[NSMenu accessibilityPerformAction:]: unrecognized selector sent to instance "];
}

static BOOL IsAppKitUnsatisfiableLayoutException (NSException* exception)
{
	/*
	 * When Auto Layout has to break a constraint, AppKit raises this exception
	 * from LAYOUT_CONSTRAINTS_NOT_SATISFIABLE, catches it, breaks one of the
	 * constraints and carries on. It happens in views TextMate does not own,
	 * such as the remote Ask Siri field in the context menu (issue #94).
	 */
	return [exception.name isEqualToString:NSGenericException] &&
	       [exception.reason isEqualToString:@"layout constraints are not satisfiable."];
}

static BOOL IsAppKitSpellServerTimeoutException (NSException* exception)
{
	/*
	 * NSSpellChecker asks AppleSpell over XPC. When that call times out,
	 * -[NSXPCSpellServerClientContext finish] raises this. The checker method
	 * on the stack is reconnectOnError:, so AppKit raises it in order to drop
	 * the dead connection and try again. The handler observes the exception
	 * before that retry (issue #101).
	 */
	return [exception.name isEqualToString:@"NSXPCSpellServerTimeoutException"];
}

BOOL OakExceptionIsExpected (NSException* exception)
{
	return [exception.name isEqualToString:@"FSExecutionErrorException"] ||
	       IsAppKitMenuAccessibilityCompatibilityException(exception) ||
	       IsAppKitUnsatisfiableLayoutException(exception) ||
	       IsAppKitSpellServerTimeoutException(exception);
}

std::string OakStackDump (int linesToSkip)
{
	void* callstack[256];
	int frames = backtrace(callstack, sizeofA(callstack));

	int n = 0;
	char trace[1024];
	for(int i = 0; i < frames && n < sizeof(trace); ++i)
		n += snprintf(trace + n, sizeof(trace) - n, "%p, ", callstack[i]);

	if(n > 2)
		trace[n - 2] = '\0';

	// ============
	// = Run atos =
	// ============

	std::string cmd = text::format("/usr/bin/xcrun atos -p %d %s | /usr/bin/tail -n +%d | /usr/bin/c++filt", getpid(), trace, linesToSkip + 1);
	char const* argv[] = { "/bin/sh", "-c", cmd.c_str(), NULL };

	int output[2];
	pipe(&output[0]);

	pid_t pid = oak::vfork();
	if(pid == 0)
	{
		close(STDOUT_FILENO); close(STDERR_FILENO);
		dup(output[1]); dup(output[1]);
		close(output[0]); close(output[1]);

		signal(SIGPIPE, SIG_DFL);

		int mib[2] = { CTL_USER, USER_CS_PATH };
		size_t len = 0;
		sysctl(mib, 2, NULL, &len, NULL, 0);
		char buf[len + 5];
		strcpy(buf, "PATH=");
		sysctl(mib, 2, buf + 5, &len, NULL, 0);

		char const* envp[] = { "LANG=en_US.UTF-8", "LC_CTYPE=en_US.UTF-8", buf, NULL };
		execve(argv[0], (char* const*)argv, (char* const*)envp);
		_exit(EXIT_FAILURE);
	}
	else if(pid != -1)
	{
		close(output[1]);

		int status = 0;
		if(waitpid(pid, &status, 0) == pid && WIFEXITED(status) && WEXITSTATUS(status) == 0)
		{
			ssize_t len;
			char buf[512];
			std::string res = "";
			while((len = read(output[0], buf, sizeof(buf))) > 0)
				res.insert(res.end(), buf, buf + len);

			close(output[0]);
			return res;
		}
	}
	return "error";
}

static std::string format (char const* format, ...) __attribute__ ((format (printf, 1, 2)));
static std::string format (char const* format, ...)
{
	char* tmp = NULL;

	va_list ap;
	va_start(ap, format);
	vasprintf(&tmp, format, ap);
	va_end(ap);

	std::string res(tmp);
	free(tmp);
	return res;
}

namespace oak
{
	std::string to_s (bool value)               { return value ? "YES" : "NO"; }
	std::string to_s (size_t value)             { return format("%zu", value); }
	std::string to_s (ssize_t value)            { return format("%zd", value); }
	std::string to_s (int value)                { return format("%d", value); }
	std::string to_s (double value)             { return format("%g", value); }
	std::string to_s (char const* value)        { return value == NULL     ? "«NULL»"     : format("\"%s\"", value); }
	std::string to_s (std::string const& value) { return value == NULL_STR ? "«NULL_STR»" : "\"" + value + "\""; }
}

void OakPrintBadAssertion (char const* lhs, char const* op, char const* rhs, std::string const& realLHS, char const* realOp, std::string const& realRHS, char const* file, int line)
{
	os_log_error(OS_LOG_DEFAULT, "%{public}s:%d: Expected (%{public}s %{public}s %{public}s), found (%{public}s %{public}s %{public}s)\n%{public}s\n", file, line, lhs, op, rhs, realLHS.c_str(), realOp, realRHS.c_str(), OakStackDump(2).c_str());
	_exit(EXIT_FAILURE);
}

@implementation OakExceptionHandlerDelegate
+ (void)load
{
	@autoreleasepool {
		[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(enableAllExceptions:) name:NSApplicationDidFinishLaunchingNotification object:NSApp];
	}
}

+ (void)enableAllExceptions:(NSNotification*)aNotification
{
	static OakExceptionHandlerDelegate* exceptionDelegate = [self new];
	[NSExceptionHandler.defaultExceptionHandler setExceptionHandlingMask:NSLogAndHandleEveryExceptionMask];
	[NSExceptionHandler.defaultExceptionHandler setDelegate:exceptionDelegate];
}

- (BOOL)exceptionHandler:(NSExceptionHandler*)sender shouldLogException:(NSException*)exception mask:(NSUInteger)mask
{
	if(OakExceptionIsExpected(exception))
		return NO;
	os_log_error(OS_LOG_DEFAULT, "%{public}@: %{public}@\n", exception.name, exception.reason);
	abort();
	return YES;
}
@end

void OakBadAssertion (char const* name, char const* format, ...)
{
	std::string info = "";
	if(format)
	{
		va_list ap;
		va_start(ap, format);
		char* buf = NULL;
		vasprintf(&buf, format, ap);
		va_end(ap);

		info = buf;
		if(!info.empty() && info.back() != '\n')
			info += "\n";

		free(buf);
	}

	os_log_error(OS_LOG_DEFAULT, "------------------------------------------------------------\n"
	    "ASSERTION FAILURE: %{public}s\n"
	    "%{public}s"
	    "------------------------------------------------------------\n"
	    "%{public}s", name, info.c_str(), OakStackDump(2).c_str());
	// os_log does not reach a terminal: say why the process is about to end
	fprintf(stderr, "ASSERTION FAILURE: %s\n%s", name, info.c_str());
	_exit(EXIT_FAILURE);
}

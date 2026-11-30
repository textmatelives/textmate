#import <Find/Find.h>
#import <Find/FFTextFieldViewController.h>

// Live growth (#204): multi-line field content grows the window (and
// shrinking the content shrinks it back), top edge anchored. Uses a
// throwaway autosave name so the real Find frame is never touched.
void test_find_field_grows_window_live ()
{
	Find* find = [[Find alloc] init];
	find.window.frameAutosaveName = @"WindowGrowthProbe";

	FFTextFieldViewController* vc = [find valueForKey:@"findTextFieldViewController"];
	vc.stringValue = @"one";
	[find.window layoutIfNeeded];
	CGFloat baseH = NSHeight(find.window.frame);
	CGFloat baseMaxY = NSMaxY(find.window.frame);

	vc.stringValue = @"one\ntwo\nthree";
	[find.window layoutIfNeeded];
	OAK_ASSERT(NSHeight(find.window.frame) > baseH + 10);
	OAK_ASSERT(fabs(NSMaxY(find.window.frame) - baseMaxY) < 1.0);

	vc.stringValue = @"one";
	[find.window layoutIfNeeded];
	OAK_ASSERT(fabs(NSHeight(find.window.frame) - baseH) < 1.0);

	[find.window close];
	[[NSUserDefaults standardUserDefaults] removeObjectForKey:@"NSWindow Frame WindowGrowthProbe"];
}

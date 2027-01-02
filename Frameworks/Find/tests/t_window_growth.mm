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

void test_find_field_growth_waits_with_results_showing ()
{
	Find* find = [[Find alloc] init];
	find.window.frameAutosaveName = @"WindowGrowthProbeResults";
	[find setValue:@YES forKey:@"showsResultsOutlineView"];

	FFTextFieldViewController* vc = [find valueForKey:@"findTextFieldViewController"];
	vc.stringValue = @"one";
	[find.window layoutIfNeeded];
	CGFloat const shownHeight = NSHeight(find.window.frame);

	// With results showing, the field grows into the results slack:
	// the window keeps its height in both directions.
	vc.stringValue = @"one\ntwo\nthree";
	[find.window layoutIfNeeded];
	OAK_ASSERT(fabs(NSHeight(find.window.frame) - shownHeight) < 1.0);

	vc.stringValue = @"one";
	[find.window layoutIfNeeded];
	OAK_ASSERT(fabs(NSHeight(find.window.frame) - shownHeight) < 1.0);

	[find.window close];
	[[NSUserDefaults standardUserDefaults] removeObjectForKey:@"NSWindow Frame WindowGrowthProbeResults"];
}
